import 'dart:async';
import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class QiblaCompassScreen extends StatefulWidget {
  const QiblaCompassScreen({super.key});

  @override
  State<QiblaCompassScreen> createState() => _QiblaCompassScreenState();
}

class _QiblaCompassScreenState extends State<QiblaCompassScreen> {
  static const EventChannel _compassChannel = EventChannel('com.alquran.app/compass');

  StreamSubscription<dynamic>? _compassSub;
  bool _isLoading = true;
  String _errorMessage = "";
  String? _sensorWarning;

  double _heading = 0.0; // ফোনের বর্তমান উত্তর দিকের কোণ (০-৩৬০)
  double? _qiblaDirection; // উত্তর দিক থেকে কাবার কোণ
  double? _distanceToKaabaKm;
  String _locationText = "";

  @override
  void initState() {
    super.initState();
    _startCompassStream();
    _loadQiblaDirection();
  }

  void _startCompassStream() {
    _compassSub = _compassChannel.receiveBroadcastStream().listen(
      (event) {
        if (!mounted) return;
        if (event is num) {
          setState(() {
            _heading = event.toDouble();
            _sensorWarning = null;
          });
        }
      },
      onError: (err) {
        if (!mounted) return;
        setState(() {
          _sensorWarning = "এই ফোনে ম্যাগনেটিক কম্পাস সেন্সর পাওয়া যায়নি।";
        });
      },
    );
  }

  @override
  void dispose() {
    _compassSub?.cancel();
    super.dispose();
  }

  Future<void> _loadQiblaDirection() async {
    setState(() {
      _isLoading = true;
      _errorMessage = "";
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _errorMessage = "আপনার ফোনে লোকেশন সার্ভিস বন্ধ আছে। দয়া করে চালু করুন।";
          _isLoading = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!mounted) return;
          setState(() {
            _errorMessage = "কিবলার দিক জানতে লোকেশন পারমিশন প্রয়োজন।";
            _isLoading = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _errorMessage = "লোকেশন পারমিশন স্থায়ীভাবে বন্ধ আছে। ফোনের সেটিংস থেকে চালু করুন।";
          _isLoading = false;
        });
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final coordinates = Coordinates(position.latitude, position.longitude);
      final qibla = Qibla(coordinates);

      final distanceMeters = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        21.4225,
        39.8262,
      );

      if (!mounted) return;
      setState(() {
        _qiblaDirection = qibla.direction;
        _distanceToKaabaKm = distanceMeters / 1000.0;
        _locationText =
            "অবস্থান: ${position.latitude.toStringAsFixed(3)}°, ${position.longitude.toStringAsFixed(3)}°";
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = "কিবলা নির্ণয় করতে সমস্যা হয়েছে: $e";
        _isLoading = false;
      });
    }
  }

  void _showCalibrateDialog() {
    _compassSub?.cancel();
    _startCompassStream();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.compass_calibration_rounded, color: AppTheme.accentGold),
            const SizedBox(width: 10),
            Text(
              LocaleService.t("কম্পাস ক্যালিব্রেট", "Calibrate Compass"),
              style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        content: Text(
          LocaleService.t(
            "সঠিক দিক পেতে আপনার ফোনটি হাতে ধরে বাতাসে ইংরেজি ৮ (∞) আকৃতিতে ৩-৪ বার ঘোরান। সেন্সর রিসেট করা হয়েছে।",
            "Move your phone in a figure-8 (∞) motion 3-4 times to calibrate the magnetic sensor. Sensor stream has been refreshed.",
          ),
          style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 14, height: 1.5),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx),
            child: Text(LocaleService.t("ঠিক আছে", "OK"), style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("কিবলা কম্পাস", "Qibla Compass"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.compass_calibration_rounded),
            tooltip: LocaleService.t("ক্যালিব্রেট করুন", "Calibrate"),
            onPressed: _showCalibrateDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: "রিফ্রেশ করুন",
            onPressed: _loadQiblaDirection,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : _errorMessage.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.location_off, color: AppTheme.error, size: 60),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 16),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: _loadQiblaDirection,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            foregroundColor: Colors.white,
                          ),
                          child: Text("আবার চেষ্টা করুন", style: GoogleFonts.hindSiliguri()),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildCompassUI(),
    );
  }

  Widget _buildCompassUI() {
    final double qiblaAngle = _qiblaDirection ?? 0.0;
    // ফোনের ঘূর্ণনের সাথে সাথে ডায়াল ও কিবলার কাঁটা ঘুরবে
    final double dialRotationRad = -_heading * (math.pi / 180.0);
    final double qiblaNeedleRad = (qiblaAngle - _heading) * (math.pi / 180.0);

    // কাবার দিকের সাথে মিলে গেছে কি না (±6 ডিগ্রির মধ্যে)
    double diff = ((qiblaAngle - _heading) + 540.0) % 360.0 - 180.0;
    final bool isAligned = diff.abs() <= 6.0 && _sensorWarning == null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.location_on, color: AppTheme.primary, size: 16),
              const SizedBox(width: 6),
              Text(
                _locationText,
                style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 13),
              ),
            ],
          ),
          if (_sensorWarning != null) ...[
            const SizedBox(height: 10),
            Text(
              _sensorWarning!,
              textAlign: TextAlign.center,
              style: GoogleFonts.hindSiliguri(color: AppTheme.error, fontSize: 13),
            ),
          ],
          const SizedBox(height: 16),

          // এলাইনমেন্ট স্ট্যাটাস ব্যাজ
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isAligned ? AppTheme.primary.withOpacity(0.2) : AppTheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isAligned ? AppTheme.primary : Colors.white.withOpacity(0.1),
              ),
            ),
            child: Text(
              isAligned ? LocaleService.t("কিবলার সঠিক দিক মিলে গেছে!", "Qibla direction aligned!") : LocaleService.t("ফোন ঘুরিয়ে কাবার তীর উপরের দিকে আনুন", "Rotate phone to point arrow upward"),
              style: GoogleFonts.hindSiliguri(
                color: isAligned ? AppTheme.primary : AppTheme.textSecondary,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // লাইভ ঘূর্ণায়মান কম্পাস
          Stack(
            alignment: Alignment.center,
            children: [
              // ঘূর্ণায়মান N/E/S/W ডায়াল
              Transform.rotate(
                angle: dialRotationRad,
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.surface,
                    border: Border.all(
                      color: isAligned ? AppTheme.primary : AppTheme.primary.withOpacity(0.45),
                      width: isAligned ? 4 : 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (isAligned ? AppTheme.primary : Colors.black).withOpacity(0.3),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: 14,
                        child: Text(
                          "N",
                          style: GoogleFonts.poppins(
                            color: AppTheme.error,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 14,
                        child: Text("S", style: GoogleFonts.poppins(color: AppTheme.textSecondary, fontSize: 14)),
                      ),
                      Positioned(
                        right: 16,
                        child: Text("E", style: GoogleFonts.poppins(color: AppTheme.textSecondary, fontSize: 14)),
                      ),
                      Positioned(
                        left: 16,
                        child: Text("W", style: GoogleFonts.poppins(color: AppTheme.textSecondary, fontSize: 14)),
                      ),
                      Container(
                        width: 190,
                        height: 190,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withOpacity(0.08), width: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // কিবলার লাইভ কাঁটা (সর্বদা কাবার দিকে নির্দেশ করবে)
              Transform.rotate(
                angle: qiblaNeedleRad,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.mosque_rounded,
                      color: isAligned ? AppTheme.primary : AppTheme.accentGold,
                      size: 30,
                    ),
                    Container(
                      width: 6,
                      height: 82,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isAligned
                              ? [AppTheme.primary, AppTheme.accentGold]
                              : [AppTheme.accentGold, AppTheme.primary],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(
                        color: AppTheme.accentGold,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      width: 4,
                      height: 55,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          // কোণ ও দূরত্ব কার্ড
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Column(
              children: [
                Text(
                  LocaleService.t("কিবলার কোণ: ${qiblaAngle.toStringAsFixed(1)}°", "Qibla Angle: ${qiblaAngle.toStringAsFixed(1)}°"),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.accentGold,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_distanceToKaabaKm != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    LocaleService.t("মক্কা থেকে দূরত্ব: প্রায় ${_distanceToKaabaKm!.toStringAsFixed(0)} কি.মি.", "Distance to Makkah: ~${_distanceToKaabaKm!.toStringAsFixed(0)} km"),
                    style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 14),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  LocaleService.t("সঠিক ফলাফলের জন্য ফোনটি সমতল রাখুন এবং চুম্বক বা ধাতব বস্তু থেকে দূরে থাকুন।", "Keep phone flat and away from magnets or metal objects."),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
