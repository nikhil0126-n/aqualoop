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
