import 'package:flutter/material.dart';
import 'explore_screen.dart';
import 'home_screen.dart';
import 'prayer_times_screen.dart';
import 'settings_screen.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    PrayerTimesScreen(),
    ExploreScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          backgroundColor: AppTheme.surface,
          selectedItemColor: AppTheme.primary,
          unselectedItemColor: AppTheme.textSecondary,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
          type: BottomNavigationBarType.fixed,
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home_rounded),
              label: LocaleService.t("হোম", "Home"),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.mosque),
              label: LocaleService.t("নামাজের সময়", "Prayers"),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.explore_rounded),
              label: LocaleService.t("এক্সপ্লোর", "Explore"),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.settings_rounded),
              label: LocaleService.t("সেটিংস", "Settings"),
            ),
          ],
        ),
      ),
    );
  }
}
