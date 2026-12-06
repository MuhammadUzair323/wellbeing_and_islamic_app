import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../domain/prayer.dart';
import '../trackers/charity_tracker.dart';
import '../trackers/dhikr_tracker.dart';
import '../trackers/fasting_tracker.dart';
import '../trackers/prayer_tracker.dart';
import '../trackers/quran_tracker.dart';

class IslamicConsistencyPage extends StatelessWidget {
  const IslamicConsistencyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final prayerTracker = context.watch<PrayerTracker>();
    final quranTracker = context.watch<QuranTracker>();
    final dhikrTracker = context.watch<DhikrTracker>();
    final fastingTracker = context.watch<FastingTracker>();
    final charityTracker = context.watch<CharityTracker>();
    final date = prayerTracker.activeDate ?? DateTime.now();

    final prayerCount = Prayer.values
        .where(
          (prayer) =>
              prayer.isObligatory &&
              prayerTracker.activeDatePrayers[prayer] == true,
        )
        .length;
    final pagesRead = quranTracker.logs
        .where((log) => _sameDay(log.date, date))
        .fold(0, (total, log) => total + log.pagesRead);
    final dhikrCount = dhikrTracker.getCountForDate(date);
    final fastsCompleted = fastingTracker.fastingLogs
        .where(
          (log) => log.isCompleted && _sameDay(log.date, date),
        )
        .length;
    final charityCount = charityTracker.charityLogs
        .where((log) => _sameDay(log.date, date))
        .length;
    final entries = [
      _PracticeEntry(
        title: 'Obligatory prayers',
        subtitle: '$prayerCount of 5 marked complete',
        progress: prayerCount / 5,
        icon: Icons.mosque_outlined,
      ),
      _PracticeEntry(
        title: 'Quran reading',
        subtitle: '$pagesRead ${pagesRead == 1 ? 'page' : 'pages'} logged',
        progress: pagesRead > 0 ? 1 : 0,
        icon: Icons.menu_book_outlined,
      ),
      _PracticeEntry(
        title: 'Dhikr',
        subtitle:
            '$dhikrCount ${dhikrCount == 1 ? 'recitation' : 'recitations'} logged',
        progress: dhikrCount > 0 ? 1 : 0,
        icon: Icons.auto_awesome_outlined,
      ),
      _PracticeEntry(
        title: 'Sunnah fasting',
        subtitle:
            '$fastsCompleted ${fastsCompleted == 1 ? 'fast' : 'fasts'} completed',
        progress: fastsCompleted > 0 ? 1 : 0,
        icon: Icons.wb_sunny_outlined,
      ),
      _PracticeEntry(
        title: 'Charity',
        subtitle:
            '$charityCount ${charityCount == 1 ? 'gift' : 'gifts'} recorded',
        progress: charityCount > 0 ? 1 : 0,
        icon: Icons.volunteer_activism_outlined,
      ),
    ];
    final completedPractices =
        entries.where((entry) => entry.progress >= 1).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Islamic Consistency')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat.yMMMMEEEEd().format(date.toLocal()),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$completedPractices of ${entries.length} practices recorded',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: completedPractices / entries.length,
                    minHeight: 8,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'A gentle overview of what you chose to track today. '
                    'Use it for reflection, not as a measure of faith.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final entry in entries) _PracticeTile(entry: entry),
        ],
      ),
    );
  }

  bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

class _PracticeEntry {
  const _PracticeEntry({
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final double progress;
  final IconData icon;
}

class _PracticeTile extends StatelessWidget {
  const _PracticeTile({required this.entry});

  final _PracticeEntry entry;

  @override
  Widget build(BuildContext context) {
    final isComplete = entry.progress >= 1;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(entry.icon),
        ),
        title: Text(entry.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entry.subtitle),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: entry.progress),
          ],
        ),
        trailing: Icon(
          isComplete ? Icons.check_circle : Icons.circle_outlined,
          color: isComplete ? Theme.of(context).colorScheme.primary : null,
        ),
      ),
    );
  }
}
