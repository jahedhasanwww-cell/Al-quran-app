import 'dart:async';
import 'dart:io';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import '../data/surah_data.dart';
import '../models/surah_model.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class _Reciter {
  final String key;
  final String nameBn;
  final String nameEn;
  final String baseUrl;

  const _Reciter({
    required this.key,
    required this.nameBn,
    required this.nameEn,
    required this.baseUrl,
  });
}

class QuranAudioScreen extends StatefulWidget {
  const QuranAudioScreen({super.key});

  @override
  State<QuranAudioScreen> createState() => _QuranAudioScreenState();
}

class _QuranAudioScreenState extends State<QuranAudioScreen> {
  static const MethodChannel _utilsChannel = MethodChannel('com.alquran.app/utils');

  static const List<_Reciter> _reciters = [
    _Reciter(
      key: 'mishary',
      nameBn: "মিশারী রাশিদ আল-আফাসী",
      nameEn: "Mishary Rashid Alafasy",
      baseUrl: "https://download.quranicaudio.com/quran/mishaari_raashid_al_3afaasee/",
    ),
    _Reciter(
      key: 'sudais',
      nameBn: "আব্দুর রহমান আস-সুদাইস",
      nameEn: "Abdul Rahman Al-Sudais",
      baseUrl: "https://download.quranicaudio.com/quran/abdurrahmaan_as-sudays/",
    ),
    _Reciter(
      key: 'maher',
      nameBn: "মাহের আল-মুয়াইকলি",
      nameEn: "Maher Al-Muaiqly",
      baseUrl: "https://download.quranicaudio.com/quran/maher_256/",
    ),
    _Reciter(
      key: 'shuraim',
      nameBn: "সউদ আশ-শুরাইম",
      nameEn: "Saud Al-Shuraim",
      baseUrl: "https://download.quranicaudio.com/quran/sa3ood_al-shuraym/",
    ),
  ];

  late AudioPlayer _player;
  int _selectedReciterIdx = 0;
  Surah? _currentSurah;
  bool _hasError = false;
  bool _isRepeat = false;
  bool _playingOffline = false;
  Timer? _sleepTimer;
  int _sleepRemainingSec = 0;

  String? _audioDir;
  Set<String> _downloadedKeys = {};
  final Map<String, double> _downloadingProgress = {};

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _setupAudioSession();
    _initOfflineDir();
  }

  Future<void> _setupAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (_) {}
  }

  Future<void> _initOfflineDir() async {
    try {
      final filesDir = await _utilsChannel.invokeMethod<String>('getFilesDir');
      if (filesDir == null || filesDir.isEmpty) return;
      final dir = Directory('$filesDir/offline_audio');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _audioDir = dir.path;
      await _refreshDownloadedSet();
    } catch (_) {}
  }

  Future<void> _refreshDownloadedSet() async {
    if (_audioDir == null) return;
    try {
      final dir = Directory(_audioDir!);
      final Set<String> found = {};
      if (await dir.exists()) {
        for (final entity in dir.listSync()) {
          if (entity is File && entity.path.endsWith('.mp3') && entity.lengthSync() > 1024) {
            final name = entity.path.split(Platform.pathSeparator).last;
            found.add(name.replaceAll('.mp3', ''));
          }
        }
      }
      if (mounted) {
        setState(() => _downloadedKeys = found);
      }
    } catch (_) {}
  }

  String _fileKey(int reciterIdx, int surahId) {
    final code = surahId.toString().padLeft(3, '0');
    return '${_reciters[reciterIdx].key}_$code';
  }

  String? _localPathFor(int reciterIdx, int surahId) {
    if (_audioDir == null) return null;
    return '$_audioDir/${_fileKey(reciterIdx, surahId)}.mp3';
  }

  Future<void> _downloadSurahAudio(Surah surah) async {
    if (_audioDir == null) await _initOfflineDir();
    final path = _localPathFor(_selectedReciterIdx, surah.id);
    if (path == null) return;
    final key = _fileKey(_selectedReciterIdx, surah.id);
    if (_downloadingProgress.containsKey(key)) return;

    setState(() => _downloadingProgress[key] = 0.01);
    final code = surah.id.toString().padLeft(3, '0');
    final url = "${_reciters[_selectedReciterIdx].baseUrl}$code.mp3";
    final file = File(path);

    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      final streamed = await client.send(request);
      if (streamed.statusCode != 200) {
        throw Exception('HTTP ${streamed.statusCode}');
      }
      final total = streamed.contentLength ?? 0;
      int received = 0;
      final sink = file.openWrite();
      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0 && mounted) {
          setState(() {
            _downloadingProgress[key] = (received / total).clamp(0.01, 0.99);
          });
        }
      }
      await sink.flush();
      await sink.close();

      if (mounted) {
        setState(() {
          _downloadingProgress.remove(key);
          _downloadedKeys.add(key);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            backgroundColor: AppTheme.surface,
            content: Text(
              LocaleService.t(
                "সূরা ${surah.nameBengali} অফলাইনের জন্য ডাউনলোড হয়েছে।",
                "Surah ${surah.nameBengali} downloaded for offline listening.",
              ),
              style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary),
            ),
          ),
        );
      }
    } catch (_) {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
      if (mounted) {
        setState(() => _downloadingProgress.remove(key));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            backgroundColor: AppTheme.surface,
            content: Text(
              LocaleService.t("ডাউনলোড ব্যর্থ হয়েছে। ইন্টারনেট চেক করুন।", "Download failed. Check your connection."),
              style: GoogleFonts.hindSiliguri(color: AppTheme.error),
            ),
          ),
        );
      }
    } finally {
      client.close();
    }
  }

  Future<void> _deleteOfflineAudio(Surah surah) async {
    final path = _localPathFor(_selectedReciterIdx, surah.id);
    if (path == null) return;
    final key = _fileKey(_selectedReciterIdx, surah.id);
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
      if (mounted) {
        setState(() => _downloadedKeys.remove(key));
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggleRepeat() async {
    final next = !_isRepeat;
    setState(() => _isRepeat = next);
    await _player.setLoopMode(next ? LoopMode.one : LoopMode.off);
  }

  void _startSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    if (minutes <= 0) {
      setState(() => _sleepRemainingSec = 0);
      return;
    }
    setState(() => _sleepRemainingSec = minutes * 60);
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_sleepRemainingSec <= 1) {
        timer.cancel();
        _player.stop();
        setState(() => _sleepRemainingSec = 0);
      } else {
        setState(() => _sleepRemainingSec--);
      }
    });
  }

  void _showSleepTimerDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.bedtime_rounded, color: AppTheme.accentGold),
            const SizedBox(width: 8),
            Text(
              LocaleService.t("স্লিপ টাইমার", "Sleep Timer"),
              style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [0, 10, 15, 30, 45, 60].map((m) {
            return ListTile(
              dense: true,
              title: Text(
                m == 0
                    ? LocaleService.t("টাইমার বন্ধ করুন", "Turn Off Timer")
                    : LocaleService.t("$m মিনিট পর বন্ধ হবে", "Stop after $m minutes"),
                style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _startSleepTimer(m);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _playSurah(Surah surah) async {
    final localPath = _localPathFor(_selectedReciterIdx, surah.id);
    final bool hasLocal = localPath != null && File(localPath).existsSync();

    setState(() {
      _currentSurah = surah;
      _hasError = false;
      _playingOffline = hasLocal;
    });
    try {
      if (hasLocal) {
        await _player.setFilePath(localPath);
      } else {
        final code = surah.id.toString().padLeft(3, '0');
        final url = "${_reciters[_selectedReciterIdx].baseUrl}$code.mp3";
        await _player.setUrl(url);
      }
      await _player.play();
    } catch (_) {
      if (mounted) {
        setState(() => _hasError = true);
      }
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$m:$s";
  }

  @override
  Widget build(BuildContext context) {
    final reciter = _reciters[_selectedReciterIdx];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("কুরআন অডিও", "Quran Audio"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: Column(
        children: [
          // কারী নির্বাচন বার
          SizedBox(
            height: 52,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              itemCount: _reciters.length,
              itemBuilder: (context, idx) {
                final r = _reciters[idx];
                final selected = idx == _selectedReciterIdx;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: selected,
                    selectedColor: AppTheme.primary,
                    backgroundColor: AppTheme.surface,
                    label: Text(
                      LocaleService.isEnglish ? r.nameEn : r.nameBn,
                      style: GoogleFonts.hindSiliguri(
                        color: selected ? Colors.white : AppTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onSelected: (_) {
                      setState(() => _selectedReciterIdx = idx);
                      if (_currentSurah != null) {
                        _playSurah(_currentSurah!);
                      }
                    },
                  ),
                );
              },
            ),
          ),

          // ১১৪টি সূরার অডিও তালিকা + অফলাইন ডাউনলোড বাটন
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(14, 8, 14, _currentSurah != null ? 135 : 20),
              itemCount: surahList.length,
              itemBuilder: (context, idx) {
                final surah = surahList[idx];
                final isPlayingThis = _currentSurah?.id == surah.id;
                final fKey = _fileKey(_selectedReciterIdx, surah.id);
                final isDownloaded = _downloadedKeys.contains(fKey);
                final dlProgress = _downloadingProgress[fKey];

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: isPlayingThis ? AppTheme.primary.withOpacity(0.16) : AppTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isPlayingThis ? AppTheme.primary : AppTheme.dividerColor,
                    ),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.primary.withOpacity(0.15),
                      child: Text(
                        surah.id.toString(),
                        style: GoogleFonts.poppins(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                    title: Text(
                      surah.nameBengali,
                      style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isDownloaded
                          ? "${LocaleService.isEnglish ? reciter.nameEn : reciter.nameBn} • ${LocaleService.t('অফলাইন', 'Offline')}"
                          : (LocaleService.isEnglish ? reciter.nameEn : reciter.nameBn),
                      style: GoogleFonts.hindSiliguri(
                        color: isDownloaded ? AppTheme.primary : AppTheme.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (dlProgress != null)
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              value: dlProgress,
                              strokeWidth: 2.5,
                              color: AppTheme.accentGold,
                            ),
                          )
                        else if (isDownloaded)
                          IconButton(
                            tooltip: LocaleService.t("অফলাইন ফাইল মুছুন", "Delete Offline MP3"),
                            icon: const Icon(Icons.offline_pin_rounded, color: AppTheme.primary, size: 22),
                            onPressed: () => _deleteOfflineAudio(surah),
                          )
                        else
                          IconButton(
                            tooltip: LocaleService.t("অফলাইনের জন্য ডাউনলোড", "Download for Offline"),
                            icon: Icon(Icons.download_for_offline_outlined, color: AppTheme.textSecondary, size: 22),
                            onPressed: () => _downloadSurahAudio(surah),
                          ),
                        Icon(
                          isPlayingThis ? Icons.graphic_eq_rounded : Icons.play_circle_fill_rounded,
                          color: isPlayingThis ? AppTheme.accentGold : AppTheme.primary,
                          size: 30,
                        ),
                      ],
                    ),
                    onTap: () => _playSurah(surah),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomSheet: _currentSurah == null
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.45), blurRadius: 16)],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StreamBuilder<Duration>(
                      stream: _player.positionStream,
                      builder: (context, snap) {
                        final pos = snap.data ?? Duration.zero;
                        final dur = _player.duration ?? Duration.zero;
                        final progress = dur.inMilliseconds > 0
                            ? (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0)
                            : 0.0;
                        return Column(
                          children: [
                            LinearProgressIndicator(
                              value: progress,
                              backgroundColor: Colors.white12,
                              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                              minHeight: 4,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(_fmt(pos), style: TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                                if (_sleepRemainingSec > 0)
                                  Text("⏱ ${_fmt(Duration(seconds: _sleepRemainingSec))}", style: TextStyle(fontSize: 10, color: AppTheme.accentGold, fontWeight: FontWeight.bold)),
                                Text(_fmt(dur), style: TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _currentSurah!.nameBengali,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              Text(
                                _hasError
                                    ? LocaleService.t("ইন্টারনেট সংযোগ চেক করুন", "Check internet connection")
                                    : (_playingOffline
                                        ? "${LocaleService.isEnglish ? reciter.nameEn : reciter.nameBn} • ${LocaleService.t('অফলাইন প্লে', 'Playing Offline')}"
                                        : (LocaleService.isEnglish ? reciter.nameEn : reciter.nameBn)),
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.hindSiliguri(
                                  color: _hasError ? AppTheme.error : (_playingOffline ? AppTheme.primary : AppTheme.textSecondary),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            _isRepeat ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                            color: _isRepeat ? AppTheme.accentGold : AppTheme.textSecondary,
                          ),
                          tooltip: LocaleService.t("রিপিট", "Repeat"),
                          onPressed: _toggleRepeat,
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.bedtime_rounded,
                            color: _sleepRemainingSec > 0 ? AppTheme.accentGold : AppTheme.textSecondary,
                          ),
                          tooltip: LocaleService.t("স্লিপ টাইমার", "Sleep Timer"),
                          onPressed: _showSleepTimerDialog,
                        ),
                        StreamBuilder<PlayerState>(
                          stream: _player.playerStateStream,
                          builder: (context, snap) {
                            final st = snap.data;
                            final loading = st?.processingState == ProcessingState.loading ||
                                st?.processingState == ProcessingState.buffering;
                            final playing = st?.playing ?? false;
                            if (loading) {
                              return const SizedBox(
                                width: 42,
                                height: 42,
                                child: Padding(
                                  padding: EdgeInsets.all(10),
                                  child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2),
                                ),
                              );
                            }
                            return IconButton(
                              iconSize: 38,
                              color: AppTheme.primary,
                              icon: Icon(playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded),
                              onPressed: () {
                                if (playing) {
                                  _player.pause();
                                } else {
                                  _player.play();
                                }
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
