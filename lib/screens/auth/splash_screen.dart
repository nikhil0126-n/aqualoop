import 'dart:async';

import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/services/auth_service.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/utils/app_routes.dart';
import 'package:aqualoops_app/screens/auth/login_screen.dart';
import 'package:aqualoops_app/screens/customer/home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.firebaseReady = false});

  /// True when Firebase was initialised in main().
  final bool firebaseReady;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), () async {
      if (!mounted) return;

      // Already signed in? Skip the login screen and load that user's data.
      if (loggedInUser == null && AuthService.instance.isSignedIn) {
        loggedInUser = await AuthService.instance.currentUserProfile();
        if (loggedInUser == null) {
          await AuthService.instance.signOut();
        } else {
          // Auth session is restored after main() preloaded public data; load
          // the signed-in user's orders, cart and notifications now.
          await loadAppData();
        }
      }
      if (!mounted) return;

      final user = loggedInUser;
      if (user == null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
        return;
      }

      // Route each role to its own home.
      if (user.isAdmin) {
        Navigator.pushReplacementNamed(context, AppRoutes.adminDashboard);
      } else if (user.isSupplier) {
        Navigator.pushReplacementNamed(context, AppRoutes.supplierDashboard);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFE8FFFF)],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.water_drop, size: 90, color: AppColors.primary),
            const SizedBox(height: 20),
            const Text(
              'AquaLoop',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pure Water Delivery',
              style: TextStyle(fontSize: 15, color: AppColors.grey),
            ),
            if (!widget.firebaseReady) ...[
              const SizedBox(height: 30),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  'Demo mode — connect Firebase to store data in the cloud.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.grey),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
