import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// Public email index used to check that an account really exists before a
/// password-reset OTP is generated.
///
/// Full `users/{uid}` profiles stay private; this collection exposes only the
/// normalized email, uid and role.
class AccountDirectory {
  AccountDirectory._();
  static final AccountDirectory instance = AccountDirectory._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  bool get _ready => Firebase.apps.isNotEmpty;

  CollectionReference<Map<String, dynamic>> get _accounts =>
      _db.collection('accountEmails');

  String _key(String email) => email.trim().toLowerCase().replaceAll(
        RegExp(r'[^a-z0-9@._-]'),
        '_',
      );

  /// True when [email] belongs to a registered account.
  ///
  /// Demo mode accepts any address so every screen remains usable without
  /// Firebase.
  Future<bool> exists(String email) async {
    if (!_ready) return true;
    final normalized = _key(email);

    final byId = await _accounts.doc(normalized).get();
    if (byId.exists) return true;

    // Backwards compatibility with accounts written before this index existed.
    final byEmail = await _accounts
        .where('email', isEqualTo: normalized)
        .limit(1)
        .get();
    return byEmail.docs.isNotEmpty;
  }

  /// Records a registered email. Called at registration and when an existing
  /// Auth account is recovered into Firestore.
  Future<void> write({
    required String email,
    required String uid,
    required String role,
  }) async {
    if (!_ready) return;
    await _accounts.doc(_key(email)).set({
      'email': _key(email),
      'uid': uid,
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
