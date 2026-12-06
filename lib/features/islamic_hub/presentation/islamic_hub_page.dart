import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wellbeing_and_islamic_app/app_config.dart';
import 'package:wellbeing_and_islamic_app/core/widgets/feature_card.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/prayer.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/dhikr/dhikr_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/dua/dua_library_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/quran/quran_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/sunnah_fasting_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/sadaqah_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/islamic_consistency_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/islamic_analytics_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/widgets/prayer_card.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/widgets/streak_card.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/prayer_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/utils/islamic_calendar.dart';

class IslamicHubPage extends StatefulWidget {
  const IslamicHubPage({super.key});

  @override
  State<IslamicHubPage> createState() => _IslamicHubPageState();
}

class _IslamicHubPageState extends State<IslamicHubPage> {
  DateTime _selectedDate = DateTime.now();
  Timer? _midnightTimer;
  String? _loadError;

  PrayerTracker get _tracker => context.read<PrayerTracker>();

  @override
  void initState() {
    super.initState();
    assert(AppConfig.isIslamicEdition);
    _loadSelectedDate();
    _startMidnightTimer();
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSelectedDate() async {
    try {
      await _tracker.loadForDate(_selectedDate);
      if (mounted && _loadError != null) {
        setState(() => _loadError = null);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadError = 'Could not load prayers: $error');
    }
  }

  void _startMidnightTimer() {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final duration = midnight.difference(now);
    _midnightTimer = Timer(duration, _onMidnight);
  }

  void _onMidnight() {
    if (mounted) {
      // If user is viewing today, update to the new day at midnight.
      final now = DateTime.now();
      if (_selectedDate.year == now.year &&
          _selectedDate.month == now.month &&
          _selectedDate.day == now.day) {
        setState(() {
          _selectedDate = DateTime.now();
        });
        _loadSelectedDate();
      }
      // Schedule next midnight
      _startMidnightTimer();
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final now = DateTime.now();
    final initialDate =
        DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020), // Reasonable minimum
      lastDate: now, // Restrict to past dates and today only
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).colorScheme.primary,
              onPrimary: Colors.white,
              surface: Theme.of(context).colorScheme.surface,
              onSurface: Colors.black,
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (!mounted) return;
    if (pickedDate != null && pickedDate != _selectedDate) {
      setState(() {
        _selectedDate =
            DateTime(pickedDate.year, pickedDate.month, pickedDate.day);
      });
      _loadSelectedDate();
    }
  }

  void _goToToday() {
    final now = DateTime.now();
    if (_selectedDate.year != now.year ||
        _selectedDate.month != now.month ||
        _selectedDate.day != now.day) {
      setState(() {
        _selectedDate = DateTime(now.year, now.month, now.day);
      });
      _loadSelectedDate();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 8,
      child: SafeArea(
        child: Column(
          children: [
            // Custom App Bar with Title and TabBar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Text(
                    'Islamic Hub',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Spacer(),
                  _buildDateSelector(context),
                ],
              ),
            ),
            _buildIslamicCalendarInfo(context),
            const SizedBox(height: 8),
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: Theme.of(context).colorScheme.primary,
              unselectedLabelColor: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.6),
              indicatorColor: Theme.of(context).colorScheme.primary,
              tabs: const [
                Tab(text: 'Prayers'),
                Tab(text: 'Quran'),
                Tab(text: 'Dhikr'),
                Tab(text: 'Duas'),
                Tab(text: 'Fasting'),
                Tab(text: 'Charity'),
                Tab(text: 'Consistency'),
                Tab(text: 'Insights'),
              ],
            ),
            const Divider(height: 1),
            Expanded(
              child: TabBarView(
                children: [
                  _buildPrayersTab(),
                  const QuranPage(),
                  const DhikrPage(),
                  const DuaLibraryPage(),
                  const SunnahFastingPage(),
                  const SadaqahPage(),
                  const IslamicConsistencyPage(),
                  const IslamicAnalyticsPage(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrayersTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDateSelector(context),
          const SizedBox(height: 12),
          _buildPrayerSection(),
          const SizedBox(height: 24),
          const Text(
            'More Islamic Features',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          FeatureCard(
            icon: Icons.menu_book_outlined,
            title: 'Quran Streak Logging',
            subtitle: 'Record daily recitation and build streaks.',
            onTap: () {
              DefaultTabController.of(context).animateTo(1);
            },
          ),
          const FeatureCard(
            icon: Icons.auto_awesome_outlined,
            title: 'Ayah & Hadith Reminder',
            subtitle: 'Receive authentic daily spiritual reminders.',
          ),
          FeatureCard(
            icon: Icons.auto_awesome_outlined,
            title: 'Dhikr & Tasbih Counter',
            subtitle: 'Count and track your daily adhkar.',
            onTap: () {
              DefaultTabController.of(context).animateTo(2);
            },
          ),
          FeatureCard(
            icon: Icons.favorite_outline,
            title: 'Dua Library',
            subtitle: 'Browse, favorite, and learn authentic supplications.',
            onTap: () {
              DefaultTabController.of(context).animateTo(3);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildIslamicCalendarInfo(BuildContext context) {
    final theme = Theme.of(context);
    final hijriDateString = IslamicCalendar.formatHijriDate(_selectedDate);
    final events = IslamicCalendar.getIslamicEvents(_selectedDate);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.calendar_month,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                hijriDateString,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          if (events.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: events.map((event) {
                return Chip(
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  label: Text(
                    event,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDateSelector(BuildContext context) {
    final bool isToday = _isSameDay(_selectedDate, DateTime.now());
    final Color labelColor = isToday
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.secondary;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Today button
        ElevatedButton.icon(
          icon: const Icon(Icons.today),
          label: const Text('Today'),
          onPressed: _goToToday,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
        ),
        const SizedBox(width: 12),
        // Date selector
        ElevatedButton.icon(
          icon: const Icon(Icons.calendar_today),
          label: Text(
            _formatDate(_selectedDate),
            style: TextStyle(color: labelColor),
          ),
          onPressed: () => _selectDate(context),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
        // Visual indicator for past dates
        if (!isToday)
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondary,
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _formatDate(DateTime date) {
    // Use intl if available, otherwise fallback to simple format.
    // For simplicity, we use a readable format without extra dependency.
    return '${_getDayName(date.weekday)}, ${date.month}/${date.day}/${date.year}';
  }

  String _getDayName(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Mon';
      case DateTime.tuesday:
        return 'Tue';
      case DateTime.wednesday:
        return 'Wed';
      case DateTime.thursday:
        return 'Thu';
      case DateTime.friday:
        return 'Fri';
      case DateTime.saturday:
        return 'Sat';
      case DateTime.sunday:
        return 'Sun';
      default:
        return '';
    }
  }

  Widget _buildPrayerSection() {
    return Consumer<PrayerTracker>(
      builder: (context, tracker, child) {
        if (_loadError != null) {
          return Card(
            child: ListTile(
              leading: const Icon(Icons.error_outline),
              title: const Text('Prayer history unavailable'),
              subtitle: Text(_loadError!),
              trailing: TextButton(
                onPressed: () {
                  setState(() => _loadError = null);
                  _loadSelectedDate();
                },
                child: const Text('Retry'),
              ),
            ),
          );
        }
        if (!tracker.isInitialized) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          );
        }

        final obligatory = Prayer.values.where((p) => p.isObligatory).toList();
        final sunnahNafl = Prayer.values.where((p) => !p.isObligatory).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Obligatory Prayers',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            StreakCard(
              streak: tracker.streak,
              completedToday: tracker.completedOnActiveDate,
              totalPrayers: tracker.totalPrayers,
              hasWarning: tracker.hasWarning,
            ),
            const SizedBox(height: 12),
            ...obligatory.map((p) => _buildPrayerCard(p, tracker)),
            if (sunnahNafl.isNotEmpty) ...[
              const SizedBox(height: 24),
              const Text(
                'Sunnah & Nafl',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              ...sunnahNafl.map((p) => _buildPrayerCard(p, tracker)),
            ],
          ],
        );
      },
    );
  }

  Widget _buildPrayerCard(Prayer prayer, PrayerTracker tracker) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: PrayerCard(
        prayer: prayer,
        completed: tracker.activeDatePrayers[prayer] ?? false,
        onToggle: () => _togglePrayer(prayer, tracker),
      ),
    );
  }

  Future<void> _togglePrayer(Prayer prayer, PrayerTracker tracker) async {
    try {
      await tracker.togglePrayer(prayer);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update prayer: $error')),
      );
    }
  }
}
