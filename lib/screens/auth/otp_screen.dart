import 'package:flutter/material.dart';

import 'package:aqualoops_app/services/otp_service.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/screens/auth/set_new_password_screen.dart';

/// Step 2 of password recovery: enter the code emailed to the user.
///
/// The code is never displayed here for real Firebase accounts. [previewCode]
/// is only supplied in local demo mode, where no mail server is available.
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.email, this.previewCode});

  /// Email the OTP was generated for (used for resending).
  final String email;

  /// The generated code, shown on screen in this build.
  final String? previewCode;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final codeController = TextEditingController();
  bool _verifying = false;
  bool _resending = false;
  late String? _previewCode;

  @override
  void initState() {
    super.initState();
    _previewCode = widget.previewCode;
  }

  @override
  void dispose() {
    codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = codeController.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the reset code')),
      );
      return;
    }

    setState(() => _verifying = true);
    try {
      await OtpService.instance.verifyOtp(widget.email, code);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(