import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wellbeing_and_islamic_app/core/widgets/tactile_tilt_card.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/trackers/focus_session_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/prayer.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/charity_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/fasting_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/prayer_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/quran_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/mood_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/routine_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/screen_time_tracker.dart';

/// Maximum content width for wide desktop/web screens (editorial canvas).
const double _kMaxContentWidth = 960.0;

class UnifiedHomePage extends StatelessWidget {
  const UnifiedHomePage({
    required this.onOpenFocus,
    required this.onOpenWellbeing,
    this.onOpenIslamic,
    this.onOpenSettings,
    super.key,
  });

  final VoidCallback onOpenFocus;
  final VoidCallback onOpenWellbeing;
  final VoidCallback? onOpenIslamic;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusSessionTracker>();
    final mood = context.watch<MoodTracker>();
    final routines = context.watch<RoutineTracker>();
    final screenTime = context.watch<ScreenTimeTracker>();
    final prayer = context.watch<PrayerTracker>();
    final quran = context.watch<QuranTracker>();
    final fasting = context.watch<FastingTracker>();
    final charity = context.watch<CharityTracker>();
    final today = DateTime.now();
    final focusMinutes = focus.getTotalMinutesForDate(today);
    final moodEntry = mood.getTodaysEntry();
    final screenLog = screenTime.getTodaysLog();
    final completedPrayers = prayer.activeDatePrayers.entries
        .where((entry) => entry.key.isObligatory && entry.value)
        .length;
    final quranPages = quran.logs
        .where((entry) => _sameDay(entry.date, today))
        .fold<int>(0, (total, entry) => total + entry.pagesRead);
    final activeHabitIds = routines.routines
        .where((routine) => routine.isActive)
        .expand((routine) => routine.habits)
        .map((habit) => habit.id)
        .toSet();
    final completedHabits = routines.logs
        .where(
          (log) =>
              activeHabitIds.contains(log.habitId) &&
              _sameDay(log.date, today) &&
              log.count > 0,
        )
        .map((log) => log.habitId)
        .toSet()
        .length;
    final totalHabits = activeHabitIds.length;
    final todayFasts = fasting.fastingLogs
        .where((entry) => entry.isCompleted && _sameDay(entry.date, today))
        .length;
    final todayCharity = charity.charityLogs
        .where((entry) => _sameDay(entry.date, today))
        .length;

    final metrics = <_HomeMetric>[
      _HomeMetric(
        title: 'Focus',
        value: '${focusMinutes}m',
        detail: focus.dailyGoal > 0
            ? 'of ${focus.dailyGoal}m daily goal'
            : 'focused today',
        icon: Icons.timer_outlined,
        progress: focus.dailyGoal > 0
            ? (focusMinutes / focus.dailyGoal).clamp(0, 1).toDouble()
            : null,
        onTap: onOpenFocus,
      ),
      _HomeMetric(
        title: 'Mood & energy',
        value: moodEntry == null ? 'Not checked in' : _moodName(moodEntry.mood),
        detail: moodEntry == null
            ? 'A quick reflection can help you notice patterns'
            : 'Energy ${moodEntry.energy} of 5',
        icon: Icons.mood_outlined,
        onTap: onOpenWellbeing,
      ),
      _HomeMetric(
        title: 'Daily habits',
        value: '$completedHabits / $totalHabits',
        detail: 'habits completed',
        icon: Icons.check_circle_outline,
        progress: totalHabits == 0 ? 0 : completedHabits / totalHabits,
        onTap: onOpenWellbeing,
      ),
      _HomeMetric(
        title: 'Screen break',
        value:
            screenLog == null ? 'Not logged' : '${screenLog.phoneFreeMinutes}m',
        detail: screenLog?.windDownCompleted == true
            ? 'wind-down completed'
            : 'phone-free today',
        icon: Icons.spa_outlined,
        onTap: onOpenWellbeing,
      ),
    ];

    if (onOpenIslamic != null) {
      metrics.addAll([
        _HomeMetric(
          title: 'Prayers',
          value: '$completedPrayers / 5',
          detail:
              prayer.activeDate == null || !_sameDay(prayer.activeDate!, today)
                  ? 'today’s check-in is loading'
                  : 'obligatory prayers recorded',
          icon: Icons.mosque_outlined,
          progress: completedPrayers / 5,
          onTap: onOpenIslamic!,
        ),
        _HomeMetric(
          title: 'Quran',
          value: '$quranPages ${quranPages == 1 ? 'page' : 'pages'}',
          detail: 'reading logged today',
          icon: Icons.menu_book_outlined,
          onTap: onOpenIslamic!,
        ),
        _HomeMetric(
          title: 'Sunnah fasting',
          value: '$todayFasts',
          detail: todayFasts == 1
              ? 'fast completed today'
              : 'fasts completed today',
          icon: Icons.wb_sunny_outlined,
          onTap: onOpenIslamic!,
        ),
        _HomeMetric(
          title: 'Giving',
          value: '$todayCharity',
          detail: todayCharity == 1
              ? 'gift recorded today'
              : 'gifts recorded today',
          icon: Icons.volunteer_activism_outlined,
          onTap: onOpenIslamic!,
        ),
      ]);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Today'),
        actions: [
          if (onOpenSettings != null)
            IconButton(
              tooltip: 'Settings and backup',
              onPressed: onOpenSettings,
              icon: const Icon(Icons.settings_outlined),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _dateLabel(today),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Build a day that supports you.',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Small check-ins are information, not a score. '
                        'Choose the next helpful step for you.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) =>
                        TactileTiltCard(child: _MetricCard(metric: metrics[index])),
                    childCount: metrics.length,
                  ),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 320,
                    mainAxisExtent: 164,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
                sliver: SliverToBoxAdapter(
                  child: TactileTiltCard(
                    child: _NextStepCard(
                      focusInitialized: focus.isInitialized,
                      moodCheckedIn: moodEntry != null,
                      habitsRemaining:
                          totalHabits == 0 ? 0 : totalHabits - completedHabits,
                      onOpenFocus: onOpenFocus,
                      onOpenWellbeing: onOpenWellbeing,
                      onOpenIslamic: onOpenIslamic,
                      islamicEdition: onOpenIslamic != null,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  static String _moodName(int mood) => switch (mood) {
        1 => 'Very low',
        2 => 'Low',
        3 => 'Steady',
        4 => 'Good',
        5 => 'Very good',
        _ => 'Checked in',
      };

  static String _dateLabel(DateTime date) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} '
        '${date.day}';
  }
}

class _HomeMetric {
  const _HomeMetric({
    required this.title,
    required this.value,
    required this.detail,
    required this.icon,
    required this.onTap,
    this.progress,
  });

  final String title;
  final String value;
  final String detail;
  final IconData icon;
  final double? progress;
  final VoidCallback onTap;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.metric});

  final _HomeMetric metric;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: metric.onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(metric.icon, size: 19, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      metric.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 13),
                ],
              ),
              const Spacer(),
              Text(
                metric.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                metric.detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              if (metric.progress case final progress?) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: progress.clamp(0, 1).toDouble(),
                  minHeight: 5,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NextStepCard extends StatelessWidget {
  const _NextStepCard({
    required this.focusInitialized,
    required this.moodCheckedIn,
    required this.habitsRemaining,
    required this.onOpenFocus,
    required this.onOpenWellbeing,
    required this.onOpenIslamic,
    required this.islamicEdition,
  });

  final bool focusInitialized;
  final bool moodCheckedIn;
  final int habitsRemaining;
  final VoidCallback onOpenFocus;
  final VoidCallback onOpenWellbeing;
  final VoidCallback? onOpenIslamic;
  final bool islamicEdition;

  @override
  Widget build(BuildContext context) {
    final title = !focusInitialized
        ? 'Preparing your dashboard'
        : !moodCheckedIn
            ? 'Start with a quick check-in'
            : habitsRemaining > 0
                ? 'Choose one small habit'
                : 'Your day is taking shape';
    final detail = !focusInitialized
        ? 'Your local trackers are loading.'
        : !moodCheckedIn
            ? 'Notice your mood and energy without judging them.'
            : habitsRemaining > 0
                ? '$habitsRemaining routine habits are still open.'
                : 'Keep using the tools that feel useful today.';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            Text(detail),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: onOpenFocus,
                  icon: const Icon(Icons.timer_outlined),
                  label: const Text('Focus'),
                ),
                OutlinedButton.icon(
                  onPressed: onOpenWellbeing,
                  icon: const Icon(Icons.favorite_outline),
                  label: const Text('Wellbeing'),
                ),
                if (islamicEdition)
                  OutlinedButton.icon(
                    onPressed: onOpenIslamic,
                    icon: const Icon(Icons.mosque_outlined),
                    label: const Text('Islamic practice'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
