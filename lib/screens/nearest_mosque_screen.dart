import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class NearestMosqueScreen extends StatefulWidget {
  const NearestMosqueScreen({super.key});

  @override
  State<NearestMosqueScreen> createState() => _NearestMosqueScreenState();
}

class _NearestMosqueScreenState extends State<NearestMosqueScreen> {
  static const MethodChannel _utilsChannel = MethodChannel('com.alquran.app/utils');

  bool _isLoading = true;
  String _error = "";
  Position? _position;

  @override
  void initState() {
    super.initState();
    _locate();
  }

  Future<void> _locate() async {
    setState(() {
      _isLoading = true;
      _error = "";
    });
    try {
      bool enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        setState(() {
          _error = LocaleService.t("লোকেশন সার্ভিস চালু করুন।", "Please enable GPS location.");
          _isLoading = false;
        });
        return;
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        setState(() {
          _error = LocaleService.t("লোকেশন পারমিশন প্রয়োজন।", "Location permission is required.");
          _isLoading = false;
        });
        return;
      }
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      if (!mounted) return;
      setState(() {
        _position = pos;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openMapsMosques() async {
    final pos = _position;
    final url = pos != null
        ? "https://www.google.com/maps/search/mosque/@${pos.latitude},${pos.longitude},15z"
        : "https://www.google.com/maps/search/mosque+near+me";
    try {
      await _utilsChannel.invokeMethod('openUrl', {'url': url});
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("নিকটস্থ মসজিদ", "Nearest Mosque"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _isLoading
              ? const CircularProgressIndicator(color: AppTheme.primary)
              : _error.isNotEmpty
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.location_off_rounded, color: AppTheme.error, size: 56),
                        const SizedBox(height: 14),
                        Text(_error, textAlign: TextAlign.center, style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary)),
                        const SizedBox(height: 18),
                        ElevatedButton(
                          onPressed: _locate,
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.white),
                          child: Text(LocaleService.t("আবার চেষ্টা করুন", "Retry"), style: GoogleFonts.hindSiliguri()),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 90,
                          height: 90,
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withOpacity(0.16),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.primary, width: 2),
                          ),
                          child: const Icon(Icons.mosque_rounded, color: AppTheme.primary, size: 46),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          LocaleService.t("আপনার আশেপাশের মসজিদ খুঁজুন", "Find Mosques Near You"),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (_position != null)
                          Text(
                            "${_position!.latitude.toStringAsFixed(4)}°, ${_position!.longitude.toStringAsFixed(4)}°",
                            style: GoogleFonts.poppins(color: AppTheme.textSecondary, fontSize: 13),
                          ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.map_rounded),
                          label: Text(
                            LocaleService.t("গুগল ম্যাপে মসজিদ দেখুন", "Open Nearby Mosques in Maps"),
                            style: GoogleFonts.hindSiliguri(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                          onPressed: _openMapsMosques,
                        ),
                      ],
                    ),
        ),
      ),
    );
  }
}
