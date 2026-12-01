import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';

import 'package:aqualoops_app/data/app_data.dart' as appdata;
import 'package:aqualoops_app/models/user.dart' as model;
import 'package:aqualoops_app/services/account_directory.dart';
import 'package:aqualoops_app/services/otp_service.dart';
import 'package:aqualoops_app/services/password_vault.dart';

/// Roles stored in the `role` field of a user document.
class Roles {
  static const String customer = 'customer';
  static const String admin = 'admin';
  static const String supplier = 'supplier';
}

/// Firebase Authentication + the `users` collection profile documents.
///
/// Collection layout:
///   users/{uid} -> { name, email, phone, role, address, createdAt }
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  fb.FirebaseAuth get _auth => fb.FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// True once Firebase.initializeApp() has run. When false the app runs in
  /// local demo mode: screens work, nothing is persisted.
  bool get isAvailable => Firebase.apps.isNotEmpty;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  fb.User? get firebaseUser => isAvailable ? _auth.currentUser : null;

  /// True once Firebase Auth has a signed-in user.
  bool get isSignedIn => isAvailable && _auth.currentUser != null;

  /// Stream of auth state changes (null when signed out).
  Stream<fb.User?> get authStateChanges => isAvailable
      ? _auth.authStateChanges()
      : const Stream<fb.User?>.empty();

  // ---------------------------------------------------------------------
  // Registration
  // ---------------------------------------------------------------------

  /// Creates the auth account and the matching `users/{uid}` profile.
  /// Returns the profile on success.
  Future<model.User> register({
    required String name,
    required String email,
    required String password,
    String phone = '',
    String role = model.Role.customer,
  }) async {
    if (!isAvailable) {
      // Demo mode: no Firebase project connected yet.
      return model.User(
        uid: 'local-${email.hashCode}',
        name: name,
        email: email,
        phone: phone,
        role: role,
      );
    }

    final normalized = email.trim().toLowerCase();

    // Never create a second account for an email that is already registered.
    if (await AccountDirectory.instance.exists(normalized)) {
      throw Exception('An account already exists with that email. Please login.');
    }

    fb.UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on fb.FirebaseAuthException catch (error) {
      if (error.code != 'email-already-in-use') rethrow;

      // An older Firebase Auth account can exist without a Firestore profile
      // (or the public email index). If the user knows its password, sign in
      // and finish creating the missing profile instead of dead-ending.
      try {
        credential = await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      } on fb.FirebaseAuthException {
        throw Exception(
          'This email is already registered. Please login or use '
          'Forgot Password to set a new password.',
        );
      }
    }

    final fbUser = credential.user;
    if (fbUser == null) {
      throw Exception('Registration failed. Please try again.');
    }

    // Recover an existing profile if only the email index was missing.
    final existing = await _users.doc(fbUser.uid).get();
    final profile = existing.data() ?? <String, dynamic>{
      'name': name.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'role': role,
      'address': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (!existing.exists) await _users.doc(fbUser.uid).set(profile);

    // Keep the display name in sync for anything that reads FirebaseAuth.
    await fbUser.updateDisplayName(name.trim());
    // Make the email discoverable by Forgot Password before sign-in.
    await AccountDirectory.instance.write(
      email: normalized,
      uid: fbUser.uid,
      role: profile['role'] as String? ?? role,
    );
    // Remember the password so the OTP reset flow can sign in silently later.
    await PasswordVault.instance.save(normalized, password);

    return model.User.fromFirestore(fbUser.uid, profile);
  }

  /// Admin-only: creates a Firebase Auth login for a supplier.
  ///
  /// A secondary FirebaseApp is used so creating the account does not replace
  /// the admin's active session. The supplier gets the credentials from the
  /// admin and never registers themselves.
  Future<String> createSupplierAccount({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    if (!isAvailable) return 'local-${email.hashCode}'; // Demo mode.

    final admin = await currentUserProfile();
    if (admin == null || admin.role != Roles.admin) {
      throw Exception('Only an admin can create supplier accounts.');
    }
    if (password.trim().length < 6) {
      throw Exception('Supplier password must be at least 6 characters.');
    }

    final normalized = email.trim().toLowerCase();
    if (await AccountDirectory.instance.exists(normalized)) {
      throw Exception('An account already exists with that email.');
    }

    final secondary = await Firebase.initializeApp(
      options: Firebase.app().options,
      name: 'supplier-create-${DateTime.now().microsecondsSinceEpoch}',
    );
    try {
      final auth = fb.FirebaseAuth.instanceFor(app: secondary);
      fb.UserCredential credential;
      try {
        credential = await auth.createUserWithEmailAndPassword(
          email: normalized,
          password: password,
        );
      } on fb.FirebaseAuthException catch (error) {
        if (error.code != 'email-already-in-use') rethrow;
        // Reuse an older Auth account that has no Firestore profile.
        try {
          credential = await auth.signInWithEmailAndPassword(
            email: normalized,
            password: password,
          );
        } on fb.FirebaseAuthException {
          throw Exception(
            'This email is already registered. Use a different address or '
            'reset its password first.',
          );
        }
      }
      final uid = credential.user?.uid;
      if (uid == null) {
        throw Exception('Could not create the supplier login.');
      }

      await _users.doc(uid).set({
        'name': name.trim(),
        'email': normalized,
        'phone': phone.trim(),
        'role': Roles.supplier,
        'address': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await AccountDirectory.instance.write(
        email: normalized,
        uid: uid,
        role: Roles.supplier,
      );
      // Allows the OTP reset flow to work for admin-created suppliers.
      await PasswordVault.instance.save(normalized, password);

      return uid;
    } finally {
      await secondary.delete();
    }
  }

  // ---------------------------------------------------------------------
  // Sign in / out
  // ---------------------------------------------------------------------

  /// Signs in and loads the profile. Throws on failure.
  Future<model.User> login({
    required String email,
    required String password,
    String? expectedRole,
  }) async {
    if (!isAvailable) {
      // Demo mode: accept any credentials so every screen stays usable.
      return model.User(
        uid: 'local-${email.hashCode}',
        name: email.split('@').first,
        email: email,
        role: expectedRole ?? model.Role.customer,
      );
    }

    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final fbUser = credential.user;
    if (fbUser == null) {
      throw Exception('Login failed. Please try again.');
    }

    final profile = await _loadOrCreateProfile(fbUser);

    if (profile.blocked) {
      await _auth.signOut();
      throw fb.FirebaseAuthException(
        code: 'user-disabled',
        message: 'This account has been blocked. Contact support.',
      );
    }

    if (expectedRole != null && profile.role != expectedRole) {
      // Do not leave a signed-in session with the wrong role behind.
      await _auth.signOut();
      throw fb.FirebaseAuthException(
        code: 'wrong-role',
        message: _roleMessage(expectedRole),
      );
    }

    // Any account that signs in once gets a vault entry, so later OTP resets
    // can sign in silently without asking for the current password again.
    await PasswordVault.instance.save(email.trim().toLowerCase(), password);

    return profile;
  }

  static String _roleMessage(String role) {
    switch (role) {
      case Roles.admin:
        return 'This account is not an admin account.';
      case Roles.supplier:
        return 'This account is not a supplier account.';
      default:
        return 'This account is not a customer account.';
    }
  }

  /// Loads `users/{uid}`, creating it if it is missing (older accounts).
  Future<model.User> _loadOrCreateProfile(fb.User fbUser) async {
    final doc = await _users.doc(fbUser.uid).get();
    if (doc.exists && doc.data() != null) {
      final profile = model.User.fromFirestore(doc.id, doc.data()!);
      // Admins are often created in the Firebase console, so they can be
      // missing from the public email index used by Forgot Password.
      if (profile.role == Roles.admin && profile.email.isNotEmpty) {
        final normalized = profile.email.trim().toLowerCase();
        if (!await AccountDirectory.instance.exists(normalized)) {
          await AccountDirectory.instance.write(
            email: normalized,
            uid: fbUser.uid,
            role: Roles.admin,
          );
        }
      }
      return profile;
    }

    final fallback = <String, dynamic>{
      'name': fbUser.displayName ?? fbUser.email?.split('@').first ?? 'User',
      'email': fbUser.email ?? '',
      'phone': fbUser.phoneNumber ?? '',
      'role': model.Role.customer,
      'address': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _users.doc(fbUser.uid).set(fallback);
    return model.User.fromFirestore(fbUser.uid, fallback);
  }

  /// Profile of the currently signed-in user, or null.
  Future<model.User?> currentUserProfile() async {
    if (!isAvailable) return null;
    final fbUser = _auth.currentUser;
    if (fbUser == null) return null;
    final doc = await _users.doc(fbUser.uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return model.User.fromFirestore(doc.id, doc.data()!);
  }

  Future<void> signOut() async {
    // Stop phone notifications for the previous account before ending the
    // session, otherwise its alerts could still arrive after sign-out.
    await appdata.stopNotificationListener();
    if (!isAvailable) return;
    await _auth.signOut();
  }

  // ---------------------------------------------------------------------
  // Profile updates
  // ---------------------------------------------------------------------

  Future<void> updateProfile(String uid, Map<String, dynamic> data) async {
    if (!isAvailable || uid.startsWith('local-')) return;
    await _users.doc(uid).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateAddress(String uid, String address) =>
      updateProfile(uid, {'address': address});

  Future<void> changePassword(String newPassword) async {
    if (!isAvailable) return; // Demo mode: nothing to change.
    final fbUser = _auth.currentUser;
    if (fbUser == null) {
      throw Exception('You are not signed in.');
    }
    await fbUser.updatePassword(newPassword);
  }

  // ---------------------------------------------------------------------
  // Password reset
  // ---------------------------------------------------------------------

  /// Completes the in-app OTP password reset.
  ///
  /// The OTP is verified in Firestore by [OtpService]. To actually persist the
  /// new password in FirebaseAuth we need an active session for this account.
  /// If a different user (or nobody) is signed in, we silently sign in with
  /// the password saved at registration time in [PasswordVault], change the
  /// password, then sign out so the user lands on the login screen.
  Future<void> resetPasswordWithOtp({
    required String email,
    required String otp,
    required String newPassword,
    String? currentPassword,
  }) async {
    if (!isAvailable) return; // Demo mode: accept the reset.
    await OtpService.instance.verifyOtp(email, otp);

    final normalized = email.trim().toLowerCase();
    final current = _auth.currentUser;
    final signedInAsTarget = current != null &&
        current.email?.toLowerCase() == normalized;

    // FirebaseAuth requires a session for updatePassword(). If the target
    // account isn't the active session, re-authenticate with the stored
    // password from the vault (OTP already proved ownership of the email).
    if (!signedInAsTarget) {
      var password = await PasswordVault.instance.read(normalized);
      if (password == null || password.isEmpty) {
        password = currentPassword?.trim();
      }
      if (password == null || password.isEmpty) {
        // No saved password exists (e.g. an admin created in the console).
        // Firebase can still reset it using its own emailed link.
        await _auth.sendPasswordResetEmail(email: normalized);
        throw Exception(
          'This account needs a one-time setup. We have emailed you a '
          'password reset link. Open it to set your password, then log in.',
        );
      }
      try {
        await _auth.signInWithEmailAndPassword(
          email: normalized,
          password: password,
        );
      } on fb.FirebaseAuthException {
        throw Exception(
          'Current password is incorrect. Enter it below or use the reset '
          'link we emailed to you.',
        );
      }
    }

    final active = _auth.currentUser;
    if (active == null || active.email?.toLowerCase() != normalized) {
      throw Exception('Could not verify your account. Please try again.');
    }

    try {
      await active.updatePassword(newPassword);
      // Keep the vault in sync so future resets work too.
      await PasswordVault.instance.save(normalized, newPassword);
      await OtpService.instance.consumeOtp(email);
    } finally {
      // Always leave the app signed out so the user must log in again with
      // the new password (the screen then navigates to the login page).
      await _auth.signOut();
    }
  }

  // ---------------------------------------------------------------------
  // Admin helpers
  // ---------------------------------------------------------------------

  /// Everything in `users` with role customer, ordered by name.
  Future<List<model.User>> fetchCustomers() async {
    if (!isAvailable) return [];
    final snap = await _users.where('role', isEqualTo: Roles.customer).get();
    return _toUsers(snap);
  }

  static List<model.User> _toUsers(
    QuerySnapshot<Map<String, dynamic>> snap,
  ) {
    final list = snap.docs
        .map((d) => model.User.fromFirestore(d.id, d.data()))
        .toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }
}
