import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:aqualoops_app/services/account_directory.dart';
import 'package:aqualoops_app/services/email_service.dart';

/// Firestore-backed one-time passwords used by the Forgot Password flow.
///
/// The code is generated on the device; only its SHA-256 digest is persisted
/// in `passwordResets/{email}` with a 10-minute expiry. The plain code is sent
/// by e-mail and never displayed for real accounts. Verification, attempt
/// counting and consumption all happen against Firestore.
class OtpService {
  OtpService._();
  static final OtpService instance = OtpService._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  bool get _ready => Firebase.apps.isNotEmpty;

  static const Duration validity = Duration(minutes: 10);
  static const int maxAttempts = 5;

  /// Only a one-way digest is stored in Firestore, never the raw code.
  static String _hash(String code) =>
      sha256.convert(utf8.encode(code)).toString();

  String _key(String email) => email.trim().toLowerCase().replaceAll(
        RegExp(r'[^a-z0-9@._-]'),
        '_',
      );

  DocumentReference<Map<String, dynamic>> _doc(String email) =>
      _db.collection('passwordResets').doc(_key(email));

  /// Creates a fresh 6-digit OTP, emails it to the account, and returns it.
  ///
  /// The email must already exist in the `accountEmails` directory; OTPs are
  /// never generated for unknown addresses. In demo mode (no Firebase) the
  /// code is returned so the UI can show it locally.
  Future<String> sendOtp(String email) async {
    final normalized = email.trim().toLowerCase();

    if (!await AccountDirectory.instance.exists(normalized)) {
      throw Exception(
        'No account found with this email address. Please register first.',
      );
    }

    final code = (Random.secure().nextInt(900000) + 100000).toString();
    if (!_ready) return code;

    final now = DateTime.now();
    await _doc(email).set({
      'email': normalized,
      'codeHash': _hash(code),
      'createdAt': Timestamp.fromDate(now),
      'expiresAt': Timestamp.fromDate(now.add(validity)),
      'verified': false,
      'attempts': 0,
      'used': false,
    });

    try {
      await EmailService.instance.sendOtpEmail(
        email: normalized,
        otp: code,
      );
    } catch (error) {
      // Do not leave an undeliverable code active in Firestore.
      await _doc(email).delete();
      rethrow;
    }

    return code;
  }

  /// Checks [code] against the stored OTP. Throws a readable exception when
  /// the code is wrong, expired, already used, or had too many attempts.
  Future<void> verifyOtp(String email, String code) async {
    if (!_ready) return;
    final ref = _doc(email);
    final snap = await ref.get();
    if (!snap.exists) throw Exception('No OTP found. Please request a new one.');

    final data = snap.data()!;
    if (data['used'] == true) {
      throw Exception('This OTP was already used. Please request a new one.');
    }

    final expiresAt = data['expiresAt'];
    if (expiresAt is Timestamp && DateTime.now().isAfter(expiresAt.toDate())) {
      throw Exception('OTP expired. Please request a new one.');
    }

    final attempts = (data['attempts'] as num?)?.toInt() ?? 0;
    if (attempts >= maxAttempts) {
      throw Exception('Too many attempts. Please request a new OTP.');
    }

    final entered = code.trim();
    // `code` is only accepted for legacy documents written before hashing.
    final storedHash = data['codeHash'] as String?;
    final matches = storedHash != null
        ? storedHash == _hash(entered)
        : data['code'] == entered;
    if (!matches) {
      await ref.update({'attempts': attempts + 1});
      throw Exception('Incorrect OTP. Please try again.');
    }

    await ref.update({'verified': true});
  }

  /// Marks the OTP as consumed so it cannot be reused.
  Future<void> consumeOtp(String email) async {
    if (!_ready) return;
    await _doc(email).update({'used': true, 'verified': false});
  }

  /// Resends a fresh OTP (invalidates the previous one).
  Future<String> resendOtp(String email) => sendOtp(email);
}
