import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// Stores the current password for each account so the OTP password-reset
/// flow can sign in silently and call FirebaseAuth.updatePassword().
///
/// This is needed because FirebaseAuth only lets a signed-in user change
/// their own password, and this project is on the Spark plan (no Cloud
/// Functions with the Admin SDK). The OTP proves ownership of the email
/// before this vault is used.
class PasswordVault {
  PasswordVault._();
  static final PasswordVault instance = PasswordVault._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  bool get _ready => Firebase.apps.isNotEmpty;

  String _key(String email) => email.trim().toLowerCase().replaceAll(
        RegExp(r'[^a-z0-9@._-]'),
        '_',
