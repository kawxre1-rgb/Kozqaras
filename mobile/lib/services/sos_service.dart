import 'dart:io';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n.dart';

/// SOS: орынды анықтап, туысқа SMS / WhatsApp жібереді немесе қоңырау шалады.
class SosService {
  static Future<Position?> position() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return null;
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 12),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  static String message(Position? pos, String? lastSeen) {
    final lines = <String>['🆘 ${L.t('sosHelp')}'];
    if (pos != null) {
      lines.add('${L.t('sosHere')} https://maps.google.com/?q=${pos.latitude.toStringAsFixed(5)},${pos.longitude.toStringAsFixed(5)}');
    }
    if (lastSeen != null && lastSeen.isNotEmpty) lines.add('${L.t('sosSaw')} $lastSeen');
    return lines.join('\n');
  }

  static String _digits(String phone) => phone.replaceAll(RegExp(r'[^\d+]'), '');

  static Future<void> sms(String phone, String text) {
    // iOS "&body=", Android "?body=" қолданады
    final sep = Platform.isIOS ? '&' : '?';
    return launchUrl(Uri.parse('sms:${_digits(phone)}${sep}body=${Uri.encodeComponent(text)}'));
  }

  static Future<void> whatsapp(String phone, String text) => launchUrl(
        Uri.parse('https://wa.me/${_digits(phone).replaceAll('+', '')}?text=${Uri.encodeComponent(text)}'),
        mode: LaunchMode.externalApplication,
      );

  static Future<void> call(String phone) => launchUrl(Uri.parse('tel:${_digits(phone)}'));
}
