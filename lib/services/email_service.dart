import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

/// Sends the password-reset OTP by email.
///
/// SMTP credentials are supplied at build time, never stored in source:
///
///   flutter build apk --debug \
///     --dart-define=SMTP_USER=you@gmail.com \
///     --dart-define=SMTP_PASS=your-16-char-app-password
///
/// Optional overrides: SMTP_HOST, SMTP_PORT, SMTP_NAME.
class EmailService {
  EmailService._();
  static final EmailService instance = EmailService._();

  static const String _host =
      String.fromEnvironment('SMTP_HOST', defaultValue: 'smtp.gmail.com');
  static const int _port =
      int.fromEnvironment('SMTP_PORT', defaultValue: 587);
  static const String _user = String.fromEnvironment('SMTP_USER');
  static const String _pass = String.fromEnvironment('SMTP_PASS');
  static const String _name =
      String.fromEnvironment('SMTP_NAME', defaultValue: 'AquaLoop');

  /// False when the APK was built without SMTP credentials.
  bool get isConfigured => _user.isNotEmpty && _pass.isNotEmpty;

  /// Sends [otp] to [email]. Throws a readable exception on failure.
  Future<void> sendOtpEmail({
    required String email,
    required String otp,
  }) async {
    if (!isConfigured) {
      throw Exception(
        'OTP email is not configured. Rebuild the app with SMTP_USER and '
        'SMTP_PASS, or contact support.',
      );
    }

    final server = SmtpServer(
      _host,
      port: _port,
      ssl: _port == 465,
      username: _user,
      password: _pass,
    );

    final message = Message()
      ..from = Address(_user, _name)
      ..recipients = [Address(email)]
      ..subject = 'Your AquaLoop password reset OTP'
      ..text = 'Your 6-digit AquaLoop password reset code is:\n\n'
          '$otp\n\n'
          'This code expires in 10 minutes. If you did not request a password '
          'reset, you can ignore this email.';

    try {
      await send(message, server);
    } catch (error) {
      throw Exception('Could not send the OTP email. $error');
    }
  }
}
