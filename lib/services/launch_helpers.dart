import 'package:url_launcher/url_launcher.dart';

/// Real external actions used by the call / message / navigate buttons.
///
/// Every method returns `true` only when the operating system actually opened
/// an app, so callers can show a helpful message when no app is available.
class LaunchHelpers {
  LaunchHelpers._();

  /// Opens the phone dialer with [phone] pre-filled.
  static Future<bool> call(String phone) =>
      _launch(Uri.parse('tel:${_phoneNumber(phone)}'));

  /// Opens the SMS app with [phone] and an optional [body] pre-filled.
  static Future<bool> sms(String phone, {String body = ''}) {
    final uri = Uri.parse(
      'sms:${_phoneNumber(phone)}?body=${Uri.encodeComponent(body)}',
    );
    return _launch(uri);
  }

  /// Opens Google Maps (browser fallback) at [address].
  static Future<bool> maps(String address) {
    final query = Uri.encodeComponent(address.trim());
    return _launch(
      Uri.parse('https://www.google.com/maps/search/?api=1&query=$query'),
    );
  }

  /// Opens the email app with a pre-filled message to [email].
  static Future<bool> email(String email, {String subject = ''}) {
    final uri = Uri.parse(
      'mailto:${email.trim()}?subject=${Uri.encodeComponent(subject)}',
    );
    return _launch(uri);
  }

  static String _phoneNumber(String value) =>
      value.replaceAll(RegExp(r'[^0-9+]'), '');

  static Future<bool> _launch(Uri uri) async {
    if (!await canLaunchUrl(uri)) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
