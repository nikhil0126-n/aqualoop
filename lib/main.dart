import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/firebase_options.dart';
import 'package:aqualoops_app/screens/auth/splash_screen.dart';
import 'package:aqualoops_app/services/notification_service.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/utils/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Enables notifications in the Android status bar. Safe to call even when
  // the phone has not granted permission yet.
  await NotificationService.instance.init();

  // Initialise Firebase. If the project has not been connected yet
  // (placeholder values in firebase_options.dart) the app still starts and
  // runs in local demo mode so every screen stays usable.
  var firebaseReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (error) {
    debugPrint('Firebase not initialised, running in local mode: $error');
  }

  if (firebaseReady) {
    try {
      await loadAppData();
    } catch (error) {
      debugPrint('Could not preload Firestore data: $error');
    }
  }

  runApp(AquaLoopApp(firebaseReady: firebaseReady));
}

class AquaLoopApp extends StatelessWidget {
  const AquaLoopApp({super.key, required this.firebaseReady});

  /// True when Firebase was initialised successfully.
  final bool firebaseReady;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AquaLoop',
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.background,
        primaryColor: AppColors.primary,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        fontFamily: 'Roboto',
      ),
      // Named routes (e.g. pushNamed(AppRoutes.login)) need this table.
      onGenerateRoute: AppRoutes.onGenerateRoute,
      home: SplashScreen(firebaseReady: firebaseReady),
    );
  }
}
