import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/user.dart';
import 'package:aqualoops_app/services/auth_service.dart';
import 'package:aqualoops_app/services/firebase_errors.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/widgets/custom_button.dart';
import 'package:aqualoops_app/widgets/custom_textfield.dart';
import 'package:aqualoops_app/screens/supplier/supplier_dashboard.dart';
import 'package:aqualoops_app/screens/auth/login_screen.dart';

class SupplierLogin extends StatefulWidget {
  const SupplierLogin({super.key});

  @override
  State<SupplierLogin> createState() => _SupplierLoginState();
}

class _SupplierLoginState extends State<SupplierLogin> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool hidePassword = true;
  bool isLoading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = emailController.text.trim();
    final password = passwordController.text;
    if (email.isEmpty) {
      _showMessage('Please enter your email');
      return;
    }
    if (password.isEmpty) {
      _showMessage('Please enter your password');
      return;
    }

    setState(() => isLoading = true);
    try {
      final profile = await AuthService.instance.login(
        email: email,
        password: password,
        expectedRole: Role.supplier,
      );
      loggedInUser = profile;
      await loadAppData();
      if (!mounted) return;
      // Remove every earlier screen so the back button never returns to Login.
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const SupplierDashboard()),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage(friendlyAuthError(error));
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Supplier Login'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 25),
            // Branded header
            const Center(
              child: CircleAvatar(
                radius: 46,
                backgroundColor: AppColors.supplierPrimary,
                child: Icon(
                  Icons.local_shipping,
                  color: Colors.white,
                  size: 44,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Center(
              child: Text(
                'AquaLoop Supplier Partner',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'Sign in to start your delivery route',
                style: TextStyle(color: AppColors.grey),
              ),
            ),
            const SizedBox(height: 35),
            CustomTextField(
              controller: emailController,
              label: 'Email',
              hint: 'supplier@aqualoops.in',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 20),
            CustomTextField(
              controller: passwordController,
              label: 'Password',
              prefixIcon: Icons.lock_outline,
              obscureText: hidePassword,
              suffixIcon: IconButton(
                icon: Icon(
                  hidePassword ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () {
                  setState(() {
                    hidePassword = !hidePassword;
                  });
                },
              ),
            ),
            const SizedBox(height: 25),
            CustomButton(
              label: 'LOGIN',
              color: AppColors.supplierPrimary,
              isLoading: isLoading,
              onPressed: _login,
            ),
            const SizedBox(height: 10),
            const Center(
              child: Text(
                'Supplier accounts are created by the admin. '
                'Use the credentials they provided.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.grey, fontSize: 12),
              ),
            ),
            const SizedBox(height: 5),
            Center(
              child: TextButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    ),
                  );
                },
                child: const Text('← Back to Customer Login'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
