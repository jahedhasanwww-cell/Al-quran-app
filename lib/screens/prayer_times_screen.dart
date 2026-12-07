import 'dart:convert';
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import '../services/location_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/locale_service.dart';
import '../services/prayer_notification_service.dart';
import '../services/prayer_settings_service.dart';
import '../services/prayer_widget_service.dart';
import '../theme/app_theme.dart';
import 'daily_prayer_tracker_screen.dart';

class _CityPreset {
  final String nameBn;
  final String nameEn;
  final double lat;
  final double lng;

  const _CityPreset(this.nameBn, this.nameEn, this.lat, this.lng);
}

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  static const List<_CityPreset> _presetCities = [
    _CityPreset("মক্কা, সৌদি আরব", "Makkah, Saudi Arabia", 21.4225, 39.8262),
    _CityPreset("মদিনা, সৌদি আরব", "Madinah, Saudi Arabia", 24.4672, 39.6111),
    _CityPreset("আবু আরিশ, জাজান", "Abu Arish, Jazan", 16.9689, 42.8325),
    _CityPreset("রিয়াদ, সৌদি আরব", "Riyadh, Saudi Arabia", 24.7136, 46.6753),
    _CityPreset("জেদ্দা, সৌদি আরব", "Jeddah, Saudi Arabia", 21.4858, 39.1925),
    _CityPreset("ঢাকা, বাংলাদেশ", "Dhaka, Bangladesh", 23.8103, 90.4125),
    _CityPreset("চট্টগ্রাম, বাংলাদেশ", "Chattogram, Bangladesh", 22.3569, 91.7832),
    _CityPreset("সিলেট, বাংলাদেশ", "Sylhet, Bangladesh", 24.8949, 91.8687),
    _CityPreset("কলকাতা, ভারত", "Kolkata, India", 22.5726, 88.3639),
    _CityPreset("দিল্লি, ভারত", "Delhi, India", 28.6139, 77.2090),
  ];

  final AudioPlayer _previewPlayer = AudioPlayer();

  PrayerTimes? _prayerTimes;
  bool _isLoading = true;
  String _errorMessage = "";
  String _cityName = "";
  bool _needsManualLocationBanner = false;
  bool _isIpEstimated = false;
  bool _masterNotifEnabled = true;
  String _selectedAzan = 'makkah';
  String? _customAzanPath;
  String? _customAzanName;

  final Map<String, bool> _prayerNotifMap = {
    'fajr': true,
    'dhuhr': true,
    'asr': true,
    'maghrib': true,
    'isha': true,
  };

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    _loadPrayerTimes();
    PrayerSettingsService.settingsChanged.addListener(_onPrayerSettingsChanged);
  }

  void _onPrayerSettingsChanged() {
    _loadPrayerTimes();
  }

  @override
  void dispose() {
    PrayerSettingsService.settingsChanged.removeListener(_onPrayerSettingsChanged);
    _previewPlayer.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final master = await PrayerNotificationService.isMasterEnabled();
    final azanKey = await PrayerNotificationService.getSelectedAzan();
    final cPath = await PrayerNotificationService.getCustomAzanPath();
    final cName = await PrayerNotificationService.getCustomAzanName();
    for (final k in _prayerNotifMap.keys.toList()) {
      _prayerNotifMap[k] = await PrayerNotificationService.isPrayerEnabled(k);
    }
    if (!mounted) return;
    setState(() {
      _masterNotifEnabled = master;
      _selectedAzan = azanKey;
      _customAzanPath = cPath;
      _customAzanName = cName;
    });
  }

  Future<void> _loadPrayerTimes({bool forceGps = false}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = "";
    });

    try {
      final loc = await LocationService.resolveLocation(forceGps: forceGps);

      final coordinates = Coordinates(loc.lat, loc.lng);
      final params = PrayerSettingsService.getCalculationParameters();

      final todayTimes = PrayerTimes.today(coordinates, params);
      await PrayerNotificationService.scheduleAllPrayers(todayTimes);
      await PrayerWidgetService.updateWidget(todayTimes);

      if (!mounted) return;
      setState(() {
        _prayerTimes = todayTimes;
        _cityName = loc.cityName;
        _isIpEstimated = loc.isFromIp;
        _needsManualLocationBanner = loc.needsManualSelection;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _selectCity(String name, double lat, double lng) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('manual_city_name', name);
    await prefs.setDouble('manual_city_lat', lat);
    await prefs.setDouble('manual_city_lng', lng);
    await _loadPrayerTimes();
  }

  Future<void> _useAutoGps() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('manual_city_name');
    await prefs.remove('manual_city_lat');
    await prefs.remove('manual_city_lng');
    await _loadPrayerTimes(forceGps: true);
  }

  void _showCityPickerDialog() {
    final searchCtrl = TextEditingController();
    bool isSearching = false;
    String? searchError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            LocaleService.t("শহর নির্বাচন করুন", "Select City"),
            style: GoogleFonts.hindSiliguri(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: searchCtrl,
                          style: TextStyle(color: AppTheme.textPrimary),
                          decoration: InputDecoration(
                            hintText: LocaleService.t("শহরের নাম লিখুন...", "Search city name..."),
                            hintStyle: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 13),
                            isDense: true,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: isSearching
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primary),
                              )
                            : const Icon(Icons.search_rounded, color: AppTheme.primary),
                        onPressed: isSearching
                            ? null
                            : () async {
                                final q = searchCtrl.text.trim();
                                if (q.isEmpty) return;
                                setDialogState(() {
                                  isSearching = true;
                                  searchError = null;
                                });
                                try {
                                  final uri = Uri.parse(
                                    'https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeComponent(q)}&limit=1',
                                  );
                                  final res = await http
                                      .get(uri, headers: {'User-Agent': 'AlQuranApp/2.1'})
                                      .timeout(const Duration(seconds: 8));
                                  if (res.statusCode == 200) {
                                    final List<dynamic> list = jsonDecode(res.body);
                                    if (list.isNotEmpty) {
                                      final item = list.first;
                                      final lat = double.parse(item['lat'].toString());
                                      final lon = double.parse(item['lon'].toString());
                                      final disp = item['display_name'].toString().split(',').take(2).join(', ');
                                      if (ctx.mounted) Navigator.pop(ctx);
                                      await _selectCity(disp, lat, lon);
                                      return;
                                    }
                                  }
                                  setDialogState(() {
                                    isSearching = false;
                                    searchError = LocaleService.t("শহর পাওয়া যায়নি।", "City not found.");
                                  });
                                } catch (_) {
                                  setDialogState(() {
                                    isSearching = false;
                                    searchError = LocaleService.t("ইন্টারনেট সংযোগ চেক করুন।", "Check internet connection.");
                                  });
                                }
                              },
                      ),
                    ],
                  ),
                  if (searchError != null) ...[
                    const SizedBox(height: 6),
                    Text(searchError!, style: GoogleFonts.hindSiliguri(color: AppTheme.error, fontSize: 12)),
                  ],
                  const SizedBox(height: 10),
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.my_location_rounded, color: AppTheme.primary),
                    title: Text(
                      LocaleService.t("অটো GPS লোকেশন ব্যবহার করুন", "Use Auto GPS Location"),
                      style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontWeight: FontWeight.bold),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _useAutoGps();
                    },
                  ),
                  const Divider(color: Colors.white12),
                  ..._presetCities.map((c) {
                    final label = LocaleService.isEnglish ? c.nameEn : c.nameBn;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.location_city_rounded, color: AppTheme.accentGold, size: 20),
                      title: Text(label, style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 14)),
                      onTap: () {
                        Navigator.pop(ctx);
                        _selectCity(label, c.lat, c.lng);
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAzanSettingsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            LocaleService.t("নামাজের আজান সেটিংস", "Prayer Azan Settings"),
            style: GoogleFonts.hindSiliguri(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...PrayerNotificationService.azanOptions.map((opt) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Radio<String>(
                      value: opt.key,
                      groupValue: _selectedAzan,
                      activeColor: AppTheme.accentGold,
                      onChanged: (val) async {
                        if (val != null) {
                          await PrayerNotificationService.setSelectedAzan(val);
                          setState(() => _selectedAzan = val);
                          setDialogState(() {});
                          if (_prayerTimes != null) {
                            await PrayerNotificationService.scheduleAllPrayers(_prayerTimes!);
                          }
                        }
                      },
                    ),
                    title: Text(
                      LocaleService.isEnglish ? opt.nameEn : opt.nameBn,
                      style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 14),
                    ),
                    trailing: opt.previewUrl.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.play_circle_fill_rounded, color: AppTheme.primary),
                            onPressed: () async {
                              try {
                                await _previewPlayer.stop();
                                await _previewPlayer.setUrl(opt.previewUrl);
                                await _previewPlayer.play();
                              } catch (_) {}
                            },
                          )
                        : null,
                  );
                }),
                const Divider(color: Colors.white12),
                if (_customAzanPath != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Radio<String>(
                      value: 'custom',
                      groupValue: _selectedAzan,
                      activeColor: AppTheme.accentGold,
                      onChanged: (val) async {
                        if (val != null) {
                          await PrayerNotificationService.setSelectedAzan(val);
                          setState(() => _selectedAzan = val);
                          setDialogState(() {});
                        }
                      },
                    ),
                    title: Text(
                      _customAzanName ?? LocaleService.t("নিজস্ব MP3 আজান", "Custom MP3 Azan"),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.hindSiliguri(color: AppTheme.accentGold, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.play_circle_fill_rounded, color: AppTheme.accentGold),
                      onPressed: () async {
                        try {
                          await _previewPlayer.stop();
                          await _previewPlayer.setFilePath(_customAzanPath!);
                          await _previewPlayer.play();
                        } catch (_) {}
                      },
                    ),
                  ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppTheme.primary.withOpacity(0.6)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.audio_file_rounded, color: AppTheme.primary),
                    label: Text(
                      LocaleService.t("ফোন থেকে MP3 আজান যোগ করুন", "Pick Local MP3 Azan"),
                      style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontWeight: FontWeight.w600),
                    ),
                    onPressed: () async {
                      final picked = await PrayerNotificationService.pickCustomMp3();
                      if (picked != null) {
                        setState(() {
                          _selectedAzan = 'custom';
                          _customAzanPath = picked['path'];
                          _customAzanName = picked['name'];
                        });
                        setDialogState(() {});
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                _previewPlayer.stop();
                PrayerNotificationService.stopPlayingAzan();
                Navigator.pop(ctx);
              },
              child: Text(
                LocaleService.t("বন্ধ করুন", "Close"),
                style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    ).then((_) => _previewPlayer.stop());
  }

  Future<void> _toggleMasterNotif(bool val) async {
    await PrayerNotificationService.setMasterEnabled(val);
    setState(() => _masterNotifEnabled = val);
    if (_prayerTimes != null) {
      await PrayerNotificationService.scheduleAllPrayers(_prayerTimes!);
    }
  }

  Future<void> _toggleSinglePrayer(String key, bool val) async {
    await PrayerNotificationService.setPrayerEnabled(key, val);
    setState(() => _prayerNotifMap[key] = val);
    if (_prayerTimes != null) {
      await PrayerNotificationService.scheduleAllPrayers(_prayerTimes!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("নামাজের সময়সূচী", "Prayer Times"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.task_alt_rounded, color: AppTheme.primary),
            tooltip: LocaleService.t("দৈনিক নামাজ ট্র্যাকার", "Daily Prayer Tracker"),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DailyPrayerTrackerScreen()),
              );
            },
          ),
          // ২. উপরে বেল আইকনের জায়গায় আজান সেটিংস আইকন
          IconButton(
            icon: const Icon(Icons.tune_rounded, color: AppTheme.accentGold),
            tooltip: LocaleService.t("আজান সেটিংস", "Azan Settings"),
            onPressed: _showAzanSettingsDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPrayerTimes,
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
                        const Icon(Icons.location_off, color: AppTheme.error, size: 56),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 15),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ElevatedButton(
                              onPressed: _loadPrayerTimes,
                              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.white),
                              child: Text(LocaleService.t("আবার চেষ্টা করুন", "Retry"), style: GoogleFonts.hindSiliguri()),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton(
                              onPressed: _showCityPickerDialog,
                              child: Text(LocaleService.t("শহর বেছে নিন", "Pick City"), style: GoogleFonts.hindSiliguri()),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              : _buildPrayerList(),
    );
  }

  Widget _buildPrayerList() {
    final pt = _prayerTimes!;
    final current = pt.currentPrayer();

    final rows = [
      {'key': 'fajr', 'prayer': Prayer.fajr, 'bn': 'ফজর', 'en': 'Fajr', 'time': pt.fajr, 'icon': Icons.wb_twilight},
      {'key': 'dhuhr', 'prayer': Prayer.dhuhr, 'bn': 'যোহর', 'en': 'Dhuhr', 'time': pt.dhuhr, 'icon': Icons.wb_sunny},
      {'key': 'asr', 'prayer': Prayer.asr, 'bn': 'আসর', 'en': 'Asr', 'time': pt.asr, 'icon': Icons.sunny_snowing},
      {'key': 'maghrib', 'prayer': Prayer.maghrib, 'bn': 'মাগরিব', 'en': 'Maghrib', 'time': pt.maghrib, 'icon': Icons.nights_stay_outlined},
      {'key': 'isha', 'prayer': Prayer.isha, 'bn': 'এশা', 'en': 'Isha', 'time': pt.isha, 'icon': Icons.bedtime},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_needsManualLocationBanner)
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppTheme.accentGold.withOpacity(0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.accentGold.withOpacity(0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_searching_rounded, color: AppTheme.accentGold),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    LocaleService.t(
                      "লোকেশন পাওয়া যায়নি, দয়া করে আপনার শহর লিখে সার্চ করুন।",
                      "Location unavailable. Please search and select your city.",
                    ),
                    style: GoogleFonts.hindSiliguri(
                      color: AppTheme.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _showCityPickerDialog,
                  child: Text(
                    LocaleService.t("সার্চ", "Search"),
                    style: GoogleFonts.hindSiliguri(color: AppTheme.accentGold, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        // ৩. শহরের নাম + এডিট/সার্চ আইকন + মাস্টার আজান নোটিফিকেশন সুইচ
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.primary.withOpacity(0.25)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded, color: AppTheme.primary, size: 16),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            _cityName.isEmpty ? LocaleService.t("অবস্থান পাওয়া যায়নি", "Unknown Location") : _cityName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.hindSiliguri(
                              color: AppTheme.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: _showCityPickerDialog,
                          borderRadius: BorderRadius.circular(8),
                          child: const Padding(
                            padding: EdgeInsets.all(4.0),
                            child: Icon(Icons.edit_location_alt_rounded, color: AppTheme.accentGold, size: 18),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isIpEstimated ? LocaleService.t("IP থেকে অনুমিত • আজান নোটিফিকেশন", "Estimated via IP • Azan Notifications") : LocaleService.t("আজান নোটিফিকেশন", "Azan Notifications"),
                      style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _masterNotifEnabled,
                activeColor: AppTheme.primary,
                onChanged: _toggleMasterNotif,
              ),
            ],
          ),
        ),

        ...rows.map((r) {
          final String key = r['key'] as String;
          final bool isCurrent = current == r['prayer'];
          final bool isEnabled = _masterNotifEnabled && (_prayerNotifMap[key] ?? true);

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isCurrent ? AppTheme.primary.withOpacity(0.16) : AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isCurrent ? AppTheme.primary : Colors.white.withOpacity(0.06),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  r['icon'] as IconData,
                  color: isCurrent ? AppTheme.primary : AppTheme.accentGold,
                  size: 24,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    LocaleService.isEnglish ? (r['en'] as String) : (r['bn'] as String),
                    style: GoogleFonts.hindSiliguri(
                      color: AppTheme.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // ৭. বাংলা ভাষায় সকাল/দুপুর/বিকাল/সন্ধ্যা/রাত ফরম্যাট
                Text(
                  LocaleService.formatPrayerTime(r['time'] as DateTime),
                  style: GoogleFonts.hindSiliguri(
                    color: isCurrent ? AppTheme.primary : AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  icon: Icon(
                    isEnabled ? Icons.notifications_active_rounded : Icons.notifications_off_outlined,
                    color: isEnabled ? AppTheme.primary : AppTheme.textSecondary,
                    size: 22,
                  ),
                  onPressed: () => _toggleSinglePrayer(key, !(_prayerNotifMap[key] ?? true)),
                ),
              ],
            ),
          );
        }),
        if (PrayerSettingsService.showNawafil) ...[
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(bottom: 10, left: 4),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: AppTheme.accentGold, size: 18),
                const SizedBox(width: 6),
                Text(
                  LocaleService.t("তাহাজ্জুদ ও নফল নামাজের সময়", "Tahajjud & Nawafil Times"),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.accentGold,
                    fontSize: 15.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          ..._buildNawafilCards(pt),
        ],
      ],
    );
  }

  List<Widget> _buildNawafilCards(PrayerTimes pt) {
    final nawafil = PrayerSettingsService.computeNawafilTimes(pt);
    final items = [
      {
        'title': LocaleService.t("তাহাজ্জুদ (উত্তম সময়)", "Tahajjud (Last Third)"),
        'time': "${LocaleService.formatPrayerTime(nawafil.tahajjudStart)} - ${LocaleService.formatPrayerTime(nawafil.tahajjudEnd)}",
        'icon': Icons.nights_stay_rounded,
      },
      {
        'title': LocaleService.t("ইশরাক (সূর্যোদয়ের পর)", "Ishraq"),
        'time': LocaleService.formatPrayerTime(nawafil.ishraqStart),
        'icon': Icons.wb_sunny_outlined,
      },
      {
        'title': LocaleService.t("চাশত / দুহা", "Chasht / Duha"),
        'time': "${LocaleService.formatPrayerTime(nawafil.chashtStart)} - ${LocaleService.formatPrayerTime(nawafil.chashtEnd)}",
        'icon': Icons.light_mode_rounded,
      },
    ];

    return items.map((item) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.accentGold.withOpacity(0.24)),
        ),
        child: Row(
          children: [
            Icon(item['icon'] as IconData, color: AppTheme.accentGold, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item['title'] as String,
                style: GoogleFonts.hindSiliguri(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              item['time'] as String,
              style: GoogleFonts.hindSiliguri(
                color: AppTheme.accentGold,
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}
