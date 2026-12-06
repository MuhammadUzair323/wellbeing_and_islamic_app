import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/charity_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/fasting_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/prayer_tracker.dart';

class IslamicAnalyticsPage extends StatefulWidget {
  const IslamicAnalyticsPage({super.key});

  @override
  State<IslamicAnalyticsPage> createState() => _IslamicAnalyticsPageState();
}

class _IslamicAnalyticsPageState extends State<IslamicAnalyticsPage> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final prayerTracker = context.watch<PrayerTracker>();
    final fastingTracker = context.watch<FastingTracker>();
    final charityTracker = context.watch<CharityTracker>();
    final today = DateTime.now();
    final end = DateTime(today.year, today.month, today.day);
    final start = DateTime(end.year, end.month, end.day - _days + 1);
    final endExclusive = end.add(const Duration(days: 1));

    return Scaffold(
      appBar: AppBar(title: const Text('Islamic Practice Insights')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'A private, non-judgmental view of what you have chosen to track.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [7, 30, 90].map((days) {
              return ChoiceChip(
                label: Text('Last $days days'),
                selected: _days == days,
                onSelected: (_) => setState(() => _days = days),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          if (!prayerTracker.isInitialized ||
              !fastingTracker.isInitialized ||
              !charityTracker.isInitialized)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else ...[
            FutureBuilder<Map<DateTime, int>>(
              future: prayerTracker.getObligatoryCompletionsByDate(
                start: start,
                end: end,
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _SectionError(
                    title: 'Prayer history',
                    message: 'Could not load prayer history: ${snapshot.error}',
                  );
                }
                if (!snapshot.hasData) {
                  return const _SectionLoading(title: 'Prayer history');
                }
                return _PrayerAnalytics(
                  days: snapshot.data!,
                  expectedDays: _days,
                );
              },
            ),
            const SizedBox(height: 8),
            _FastingAnalytics(
              tracker: fastingTracker,
              start: start,
              endExclusive: endExclusive,
            ),
            const SizedBox(height: 8),
            _CharityAnalytics(
              tracker: charityTracker,
              start: start,
              endExclusive: endExclusive,
            ),
          ],
        ],
      ),
    );
  }
}

class _PrayerAnalytics extends StatelessWidget {
  const _PrayerAnalytics({required this.days, required this.expectedDays});

  final Map<DateTime, int> days;
  final int expectedDays;

  @override
  Widget build(BuildContext context) {
    final completed = days.values.fold<int>(0, (total, count) => total + count);
    final possible = expectedDays * 5;
    final progress = possible == 0 ? 0.0 : completed / possible;
    final recent = days.entries.toList().reversed.take(7).toList().reversed;
    return _AnalyticsCard(
      title: 'Obligatory prayers',
      icon: Icons.mosque_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$completed of $possible prayer markers',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: progress.clamp(0, 1)),
          const SizedBox(height: 8),
          Text(
            'Daily completions · most recent 7 days',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          for (final entry in recent)
            _DailyCountRow(
              label: DateFormat.E().format(entry.key),
              detail: DateFormat.MMMd().format(entry.key),
              count: entry.value,
              maximum: 5,
            ),
        ],
      ),
    );
  }
}

class _FastingAnalytics extends StatelessWidget {
  const _FastingAnalytics({
    required this.tracker,
    required this.start,
    required this.endExclusive,
  });

  final FastingTracker tracker;
  final DateTime start;
  final DateTime endExclusive;

  @override
  Widget build(BuildContext context) {
    final logs = tracker.getFastsForRange(start, endExclusive);
    final completed = logs.where((log) => log.isCompleted).length;
    final rate = tracker.getCompletionRateForRange(start, endExclusive);
    final breakdown = tracker.getCompletedMonthlyBreakdown(DateTime.now());
    final completedByType = <String, int>{};
    for (final log in logs.where((log) => log.isCompleted)) {
      completedByType.update(
        log.type.displayName,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }

    return _AnalyticsCard(
      title: 'Voluntary fasting',
      icon: Icons.wb_sunny_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$completed completed · ${logs.length} logged',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: rate),
          const SizedBox(height: 4),
          Text(
            logs.isEmpty
                ? 'No fasts recorded in this period.'
                : 'Completion rate ${(rate * 100).round()}%',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (completedByType.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: completedByType.entries
                  .map((entry) => Chip(
                        label: Text('${entry.key}: ${entry.value}'),
                        visualDensity: VisualDensity.compact,
                      ))
                  .toList(),
            ),
          ],
          if (breakdown.values.any((count) => count > 0))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'This month: ${breakdown.values.fold<int>(0, (sum, count) => sum + count)} completed',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _CharityAnalytics extends StatelessWidget {
  const _CharityAnalytics({
    required this.tracker,
    required this.start,
    required this.endExclusive,
  });

  final CharityTracker tracker;
  final DateTime start;
  final DateTime endExclusive;

  @override
  Widget build(BuildContext context) {
    final totals =
        tracker.getAmountsByCurrency(start: start, end: endExclusive);
    final count = tracker.getCharityCountForRange(start, endExclusive);
    final jariyah = tracker.getAmountsByCurrency(
      start: start,
      end: endExclusive,
      sadaqahJariyahOnly: true,
    );
    return _AnalyticsCard(
      title: 'Charity & sadaqah',
      icon: Icons.volunteer_activism_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count ${count == 1 ? 'gift' : 'gifts'} recorded',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (totals.isEmpty)
            const Text('No charity entries recorded in this period.')
          else ...[
            for (final entry in totals.entries)
              _AmountRow(label: entry.key, amount: entry.value),
            if (jariyah.isNotEmpty) ...[
              const Divider(height: 20),
              Text(
                'Sadaqah Jariyah included in totals',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              for (final entry in jariyah.entries)
                _AmountRow(label: entry.key, amount: entry.value),
            ],
          ],
          const SizedBox(height: 8),
          Text(
            'Different currencies are kept separate; no exchange rates are assumed.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _AnalyticsCard extends StatelessWidget {
  const _AnalyticsCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(title, style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _DailyCountRow extends StatelessWidget {
  const _DailyCountRow({
    required this.label,
    required this.detail,
    required this.count,
    required this.maximum,
  });

  final String label;
  final String detail;
  final int count;
  final int maximum;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 42, child: Text(label)),
          SizedBox(
            width: 54,
            child: Text(detail, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: LinearProgressIndicator(value: count / maximum),
          ),
          SizedBox(
            width: 38,
            child: Text(
              '$count / $maximum',
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({required this.label, required this.amount});

  final String label;
  final double amount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(NumberFormat.currency(name: label).format(amount)),
        ],
      ),
    );
  }
}

class _SectionLoading extends StatelessWidget {
  const _SectionLoading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 10),
            Text('Loading $title...'),
          ],
        ),
      ),
    );
  }
}

class _SectionError extends StatelessWidget {
  const _SectionError({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.error_outline),
        title: Text(title),
        subtitle: Text(message),
      ),
    );
  }
}
