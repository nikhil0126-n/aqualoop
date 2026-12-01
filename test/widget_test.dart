// Basic smoke tests for the AquaLoop app.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqualoops_app/main.dart';
import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/screens/auth/forgot_password_screen.dart';
import 'package:aqualoops_app/screens/auth/login_screen.dart';
import 'package:aqualoops_app/screens/auth/otp_screen.dart';
import 'package:aqualoops_app/screens/auth/register_screen.dart';
import 'package:aqualoops_app/screens/auth/set_new_password_screen.dart';
import 'package:aqualoops_app/screens/auth/splash_screen.dart';
import 'package:aqualoops_app/screens/customer/home_screen.dart';

import 'load_fonts.dart';

void main() {
  // app_data holds top-level globals that would otherwise leak between tests.
  setUpAll(loadRealFonts);

  setUp(() {
    loggedInUser = null;
    clearCart();
    orders.clear();
  });
  testWidgets('shows the splash screen on launch', (WidgetTester tester) async {
    await tester.pumpWidget(const AquaLoopApp(firebaseReady: false));

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('AquaLoop'), findsOneWidget);
    expect(find.text('Pure Water Delivery'), findsOneWidget);

    // Flush the splash Timer so it isn't left pending at the end of the test.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });

  testWidgets('navigates from splash to login after 2 seconds',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AquaLoopApp(firebaseReady: false));

    // Advance past the splash Timer.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('forgot password → OTP opens the set password screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AquaLoopApp(firebaseReady: false));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    // Open Forgot Password from the login screen.
    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);

    // Type the email and send the code.
    await tester.enterText(find.byType(TextField).first, 'user@example.com');
    await tester.pumpAndSettle();
    await tester.tap(find.text('SEND OTP'));
    await tester.pumpAndSettle();
    expect(find.byType(OtpScreen), findsOneWidget);

    // Verify it → must land on Set New Password (not back on Login).
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('VERIFY CODE'));
    await tester.pumpAndSettle();

    expect(find.byType(SetNewPasswordScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('set new password → SAVE & LOGIN returns to login',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AquaLoopApp(firebaseReady: false));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'user@example.com');
    await tester.pumpAndSettle();
    await tester.tap(find.text('SEND OTP'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('VERIFY CODE'));
    await tester.pumpAndSettle();
    expect(find.byType(SetNewPasswordScreen), findsOneWidget);

    // Fill both password fields and submit.
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'aquapass');
    await tester.enterText(fields.at(1), 'aquapass');
    await tester.pumpAndSettle();

    await tester.tap(find.text('SAVE & LOGIN'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(SetNewPasswordScreen), findsNothing);
  });

  testWidgets('back after login must not reopen the login screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AquaLoopApp(firebaseReady: false));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);

    // Log in with credentials.
    await tester.enterText(find.byType(TextField).at(0), 'user@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'aquapass');
    await tester.pumpAndSettle();
    await tester.tap(find.text('LOGIN'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    // Press the system back button.
    final NavigatorState navigator = Navigator.of(
      tester.element(find.byType(HomeScreen)),
    );
    final bool handled = await navigator.maybePop();
    await tester.pumpAndSettle();

    // Login must NOT come back — Home stays the root, or the app exits.
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(handled, isFalse, reason: 'nothing left to pop → app closes');
  });

  testWidgets('back after login via the Register round-trip stays on Home',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AquaLoopApp(firebaseReady: false));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    // Login → Create Account → back to Login (used to stack a 2nd Login).
    await tester.ensureVisible(find.text('Create Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.ensureVisible(find.text('LOGIN'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'user@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'aquapass');
    await tester.pumpAndSettle();
    await tester.tap(find.text('LOGIN'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    final navigator = Navigator.of(
      tester.element(find.byType(HomeScreen)),
    );
    await navigator.maybePop();
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('OTP screen fits a small screen with no overflow',
      (WidgetTester tester) async {
    // A short viewport, the situation that produced the yellow/black stripes.
    tester.view.physicalSize = const Size(360, 480);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: OtpScreen(email: 'user@example.com')),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.text('VERIFY CODE'), findsOneWidget);
  });
}
