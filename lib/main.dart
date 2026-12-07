import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/arabic_font_service.dart';
import 'services/auth_sync_service.dart';
import 'services/font_size_service.dart';
import 'services/hijri_date_service.dart';
import 'services/locale_service.dart';
import 'services/prayer_settings_service.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';
import 'screens/main_navigation.dart';
import 'screens/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocaleService.init();
  await HijriDateService.init();
  await PrayerSettingsService.init();
  await ThemeService.init();
  await FontSizeService.init();
  await ArabicFontService.init();
  await AuthSyncService.initFirebaseSafely();

  final prefs = await SharedPreferences.getInstance();
  final bool onboardingDone = prefs.getBool(OnboardingScreen.kOnboardingDoneKey) ?? false;

  runApp(MyApp(showOnboarding: !onboardingDone));
}

class MyApp extends StatelessWidget {
  final bool showOnboarding;

  const MyApp({super.key, required this.showOnboarding});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.langNotifier,
      builder: (context, langCode, _) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: ThemeService.themeModeNotifier,
          builder: (context, themeMode, _) {
            return ValueListenableBuilder<String>(
              valueListenable: ArabicFontService.fontNotifier,
              builder: (context, fontKey, _) {
                final isLight = ThemeService.isCurrentlyLight;
                SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
                ));

                return ScreenUtilInit(
                  designSize: const Size(375, 812),
                  minTextAdapt: true,
                  splitScreenMode: true,
                  builder: (context, child) {
                    return MaterialApp(
                      title: LocaleService.t('আল-কুরআন', 'Al-Quran'),
                      debugShowCheckedModeBanner: false,
                      theme: AppTheme.lightTheme,
                      darkTheme: AppTheme.darkTheme,
                      themeMode: themeMode,
                      home: showOnboarding ? const OnboardingScreen() : const MainNavigation(),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}
