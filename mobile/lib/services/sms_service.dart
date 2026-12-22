import 'package:url_launcher/url_launcher.dart';

/// Emergency dialer helper (2G SMS fallback relay is added in Milestone 2+).
class SmsService {
  const SmsService._();

  static Future<bool> dialEmergencyNumber(String number) async {
    final Uri uri = Uri(scheme: 'tel', path: number);
    if (!await canLaunchUrl(uri)) return false;
    return launchUrl(uri);
  }
}

