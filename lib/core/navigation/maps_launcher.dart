import 'dart:io';
import 'package:url_launcher/url_launcher.dart';
import '../../repo/building.dart';

class MapsLauncher {
  static Future<void> openDirections({
    required double fromLat,
    required double fromLng,
    required Building to,
  }) async {
    final destLat = to.lat;
    final destLng = to.lng;

    // ✅ ANDROID: true turn-by-turn navigation
    if (Platform.isAndroid) {
      final navUri = Uri.parse('google.navigation:q=$destLat,$destLng&mode=w');
      final ok = await launchUrl(navUri, mode: LaunchMode.externalApplication);

      if (ok) return;

      // fallback (opens directions screen)
      final googleFallback = Uri.parse(
        'https://www.google.com/maps/dir/?api=1'
            '&origin=$fromLat,$fromLng'
            '&destination=$destLat,$destLng'
            '&travelmode=walking'
            '&navigate=yes',
      );
      await launchUrl(googleFallback, mode: LaunchMode.externalApplication);
      return;
    }

    // ✅ IOS: Apple Maps walking directions (turn-by-turn)
    final apple = Uri.parse(
      'http://maps.apple.com/?saddr=$fromLat,$fromLng&daddr=$destLat,$destLng&dirflg=w',
    );

    await launchUrl(apple, mode: LaunchMode.externalApplication);
  }
}
