import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'locale_service.dart';
import 'prayer_settings_service.dart';

class ResolvedLocation {
  final double lat;
  final double lng;
  final String cityName;
  final bool isFromIp;
  final bool isManual;
  final bool needsManualSelection;

  const ResolvedLocation({
    required this.lat,
    required this.lng,
    required this.cityName,
    this.isFromIp = false,
    this.isManual = false,
    this.needsManualSelection = false,
  });
}

class LocationService {
  static Future<ResolvedLocation> resolveLocation({bool forceGps = false}) async {
    final prefs = await SharedPreferences.getInstance();

    if (!forceGps) {
      final manualLat = prefs.getDouble('manual_city_lat');
      final manualLng = prefs.getDouble('manual_city_lng');
      final manualName = prefs.getString('manual_city_name');
      if (manualLat != null && manualLng != null && manualName != null) {
        return ResolvedLocation(
          lat: manualLat,
          lng: manualLng,
          cityName: manualName,
          isManual: true,
        );
      }
    }

    // 1. Try GPS cleanly without crashing if denied or disabled
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always) {
          final pos = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.medium,
          ).timeout(const Duration(seconds: 8));
          await PrayerSettingsService.saveLastCoordinates(pos.latitude, pos.longitude);
          final city = await reverseGeocodeCity(pos.latitude, pos.longitude);
          return ResolvedLocation(
            lat: pos.latitude,
            lng: pos.longitude,
            cityName: city,
          );
        }
      }
    } catch (_) {}

    // 2. Fallback: Estimate city from IP Address
    final ipLoc = await _estimateFromIp();
    if (ipLoc != null) {
      await PrayerSettingsService.saveLastCoordinates(ipLoc.lat, ipLoc.lng);
      return ipLoc;
    }

    // 3. Final graceful fallback: never crash, prompt user to pick city
    return ResolvedLocation(
      lat: 21.4225,
      lng: 39.8262,
      cityName: LocaleService.t("মক্কা, সৌদি আরব", "Makkah, Saudi Arabia"),
      needsManualSelection: true,
    );
  }

  static Future<ResolvedLocation?> _estimateFromIp() async {
    try {
      final res = await http
          .get(
            Uri.parse('https://ipapi.co/json/'),
            headers: {'User-Agent': 'AlQuranApp/2.5'},
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final lat = (data['latitude'] as num?)?.toDouble();
        final lng = (data['longitude'] as num?)?.toDouble();
        final city = (data['city'] ?? '').toString().trim();
        final country = (data['country_name'] ?? '').toString().trim();
        if (lat != null && lng != null) {
          final label = [city, country].where((s) => s.isNotEmpty).join(', ');
          return ResolvedLocation(
            lat: lat,
            lng: lng,
            cityName: label.isNotEmpty ? label : "${lat.toStringAsFixed(2)}°, ${lng.toStringAsFixed(2)}°",
            isFromIp: true,
          );
        }
      }
    } catch (_) {}

    try {
      final res = await http
          .get(Uri.parse('https://ipwho.is/'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        if (data['success'] == true) {
          final lat = (data['latitude'] as num?)?.toDouble();
          final lng = (data['longitude'] as num?)?.toDouble();
          final city = (data['city'] ?? '').toString().trim();
          final country = (data['country'] ?? '').toString().trim();
          if (lat != null && lng != null) {
            final label = [city, country].where((s) => s.isNotEmpty).join(', ');
            return ResolvedLocation(
              lat: lat,
              lng: lng,
              cityName: label.isNotEmpty ? label : "${lat.toStringAsFixed(2)}°, ${lng.toStringAsFixed(2)}°",
              isFromIp: true,
            );
          }
        }
      }
    } catch (_) {}

    return null;
  }

  static Future<String> reverseGeocodeCity(double lat, double lng) async {
    try {
      final lang = LocaleService.isEnglish ? 'en' : 'bn';
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&accept-language=$lang',
      );
      final res = await http
          .get(uri, headers: {'User-Agent': 'AlQuranApp/2.5'})
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final addr = data['address'] as Map<String, dynamic>?;
        if (addr != null) {
          final city = addr['city'] ?? addr['town'] ?? addr['village'] ?? addr['county'] ?? addr['state'];
          final country = addr['country'];
          if (city != null && country != null) return "$city, $country";
          if (city != null) return city.toString();
        }
      }
    } catch (_) {}
    return "${lat.toStringAsFixed(2)}°, ${lng.toStringAsFixed(2)}°";
  }
}
