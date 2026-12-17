import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import 'package:wellbeing_and_islamic_app/core/onboarding/onboarding_page.dart';
import 'package:wellbeing_and_islamic_app/core/settings/app_settings_tracker.dart';
import 'package:wellbeing_and_islamic_app/core/theme/app_theme.dart';
import 'package:wellbeing_and_islamic_app/features/dashboard/presentation/unified_home_page.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/presentation/focus_dashboard_page.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/trackers/focus_session_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/islamic_hub_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/prayer_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/quran_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/dhikr_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/dua_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/fasting_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/charity_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/screen_time_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/mood_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/routine_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/presentation/wellbeing_dashboard_page.dart';
import 'package:wellbeing_and_islamic_app/features/settings/presentation/app_settings_page.dart';

void main() {
  runApp(const WellbeingApp());
}

class WellbeingApp extends StatelessWidget {
  const WellbeingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppSettingsTracker()),
        ChangeNotifierProvider(create: (_) => FocusSessionTracker()),
        ChangeNotifierProvider(create: (_) => PrayerTracker()),
        ChangeNotifierProvider(create: (_) => QuranTracker()),
        ChangeNotifierProvider(create: (_) => DhikrTracker()),
        ChangeNotifierProvider(create: (_) => DuaTracker()),
        ChangeNotifierProvider(create: (_) => FastingTracker()),
        ChangeNotifierProvider(create: (_) => CharityTracker()),
        ChangeNotifierProvider(create: (_) => ScreenTimeTracker()),
        ChangeNotifierProvider(create: (_) => MoodTracker()),
        ChangeNotifierProvider(create: (_) => RoutineTracker()),
      ],
      child: Consumer<AppSettingsTracker>(
        builder: (context, settings, child) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: settings.isIslamicEdition
              ? 'Focus Shield & Islamic Wellbeing Suite'
              : 'Focus Shield',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: settings.themeMode,
          home: const RootEntry(),
        ),
      ),
    );
  }
}

/// Decides between the first-run onboarding flow and the main dashboard,
/// persisting the choice via SharedPreferences (StorageKeys.hasSeenOnboarding).
class RootEntry extends StatefulWidget {
  const RootEntry({super.key});

  @override
  State<RootEntry> createState() => _RootEntryState();
}

class _RootEntryState extends State<RootEntry> {
  bool _decided = false;
  bool _showOnboarding = false;

  @override
  void initState() {
    super.initState();
    _checkOnboarding();
  }

  Future<void> _checkOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool(StorageKeys.hasSeenOnboarding) ?? false;
    if (!mounted) return;
    setState(() {
      _showOnboarding = !seen;
      _decided = true;
    });
  }

  void _completeOnboarding() {
    SharedPreferences.getInstance().then(
      (prefs) => prefs.setBool(StorageKeys.hasSeenOnboarding, true),
    );
    setState(() => _showOnboarding = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_decided) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_showOnboarding) {
      return OnboardingPage(onCompleted: _completeOnboarding);
    }
    return const HomeDashboard();
  }
}

class HomeDashboard extends StatefulWidget {
  const HomeDashboard({super.key});

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AppSettingsTracker>().initialize();
      context.read<FocusSessionTracker>().initialize();
      context.read<QuranTracker>().initialize();
      context.read<DhikrTracker>().initialize();
      context.read<DuaTracker>().initialize();
      context.read<FastingTracker>().initialize();
      context.read<CharityTracker>().initialize();
      context.read<ScreenTimeTracker>().initialize();
      context.read<MoodTracker>().initialize();
      context.read<RoutineTracker>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final islamicEdition = context.watch<AppSettingsTracker>().isIslamicEdition;
    const focusIndex = 1;
    final islamicIndex = islamicEdition ? 2 : null;
    final wellbeingIndex = islamicEdition ? 3 : 2;
    final pages = <Widget>[
      UnifiedHomePage(
        onOpenFocus: () => _selectPage(focusIndex),
        onOpenIslamic:
            islamicIndex == null ? null : () => _selectPage(islamicIndex),
        onOpenWellbeing: () => _selectPage(wellbeingIndex),
        onOpenSettings: _openSettings,
      ),
      const FocusDashboardPage(),
      if (islamicEdition) const IslamicHubPage(),
      const WellbeingDashboardPage(),
    ];

    final items = <BottomNavigationBarItem>[
      const BottomNavigationBarItem(
        icon: Icon(Icons.home_outlined),
        label: 'Home',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.shield_moon_outlined),
        label: 'Focus Engine',
      ),
      if (islamicEdition)
        const BottomNavigationBarItem(
          icon: Icon(Icons.mosque_outlined),
          label: 'Islamic Hub',
        ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.favorite_outline),
        label: 'Wellbeing',
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex.clamp(0, pages.length - 1).toInt(),
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex.clamp(0, items.length - 1).toInt(),
        onTap: (index) => setState(() => _currentIndex = index),
        items: items,
      ),
    );
  }

  void _selectPage(int index) {
    setState(() => _currentIndex = index);
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => const AppSettingsPage(),
      ),
    );
  }
}
