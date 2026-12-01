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