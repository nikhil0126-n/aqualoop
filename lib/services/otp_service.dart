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