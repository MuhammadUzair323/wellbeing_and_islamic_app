import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;
import '../domain/mood_entry.dart';
import '../trackers/mood_tracker.dart';

enum MoodHistoryRange {
  sevenDays('7 days', 7),
  thirtyDays('30 days', 30),
  all('All history', null);

  const MoodHistoryRange(this.label, this.days);
  final String label;
  final int? days;
}

class MoodJournalPage extends StatefulWidget {
  const MoodJournalPage({super.key});

  @override
  State<MoodJournalPage> createState() => _MoodJournalPageState();
}

class _MoodJournalPageState extends State<MoodJournalPage> {
  MoodHistoryRange _range = MoodHistoryRange.sevenDays;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<MoodTracker>(
        builder: (context, tracker, child) {
          if (!tracker.isInitialized) {
            if (tracker.initializationError != null) {
              return _TrackerLoadError(
                message: tracker.initializationError!,
                onRetry: tracker.initialize,
              );
            }
            return const Center(child: CircularProgressIndicator());
          }
          final now = DateTime.now();
          final end = DateTime(now.year, now.month, now.day);
          final start = _range.days == null
              ? DateTime(1)
              : DateTime(end.year, end.month, end.day - _range.days! + 1);
          final filteredEntries = _range == MoodHistoryRange.all
              ? tracker.entries
              : tracker.getEntriesBetween(start, end);
          final chartStart = DateTime(end.year, end.month, end.day - 29);
          final chartEntries = tracker.getEntriesBetween(chartStart, end);
          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              _MoodOverview(tracker: tracker),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SegmentedButton<MoodHistoryRange>(
                  segments: [
                    for (final range in MoodHistoryRange.values)
                      ButtonSegment(
                        value: range,
                        label: Text(range.label),
                      ),
                  ],
                  selected: {_range},
                  onSelectionChanged: (selected) =>
                      setState(() => _range = selected.first),
                ),
              ),
              if (_range == MoodHistoryRange.all)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: _MoodTrendChart(
                    entries: chartEntries,
                    start: chartStart,
                    days: 30,
                    title: 'Recent 30-day mood and energy trend',
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: _MoodTrendChart(
                    entries: filteredEntries,
                    start: start,
                    days: _range.days!,
                    title: 'Mood and energy trend',
                  ),
                ),
              if (filteredEntries.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: _MoodEmptyState(
                    hasHistory: tracker.entries.isNotEmpty,
                    rangeLabel: _range.label,
                    onCheckIn: () => _editEntry(context),
                  ),
                )
              else
                for (final entry in filteredEntries)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                    child: _MoodEntryTile(
                      entry: entry,
                      onEdit: () => _editEntry(context, entry),
                      onDelete: () => _deleteEntry(context, entry),
                    ),
                  ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editEntry(context),
        icon: const Icon(Icons.edit_note_outlined),
        label: const Text('Daily check-in'),
      ),
    );
  }

  Future<void> _editEntry(BuildContext context, [MoodEntry? existing]) async {
    final tracker = context.read<MoodTracker>();
    final formKey = GlobalKey<FormState>();
    var gratitudeText = existing?.gratitudeList.join('\n') ?? '';
    var promptText = existing?.promptResponse ?? '';
    var notesText = existing?.notes ?? '';
    JournalPrompt? selectedPrompt;
    for (final prompt in JournalPrompt.values) {
      if (prompt.text == existing?.promptTitle) selectedPrompt = prompt;
    }
    var mood = existing?.mood ?? 3;
    var energy = existing?.energy ?? 3;
    var prayerQuality = existing?.prayerQuality ?? 3;
    var focusQuality = existing?.focusQuality ?? 3;
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Daily check-in' : 'Edit check-in'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _RatingSelector(
                      label: 'How is your mood?',
                      value: mood,
                      onChanged: (value) => setDialogState(() => mood = value),
                    ),
                    _RatingSelector(
                      label: 'How is your energy?',
                      value: energy,
                      onChanged: (value) =>
                          setDialogState(() => energy = value),
                    ),
                    _RatingSelector(
                      label: 'Spiritual connection (optional)',
                      value: prayerQuality,
                      onChanged: (value) =>
                          setDialogState(() => prayerQuality = value),
                    ),
                    _RatingSelector(
                      label: 'Focus quality (optional)',
                      value: focusQuality,
                      onChanged: (value) =>
                          setDialogState(() => focusQuality = value),
                    ),
                    TextFormField(
                      initialValue: gratitudeText,
                      maxLines: 3,
                      maxLength: 300,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Gratitude (one item per line)',
                      ),
                      validator: (value) {
                        final items = (value ?? '')
                            .split('\n')
                            .where((item) => item.trim().isNotEmpty);
                        return items.length > 10
                            ? 'Add up to 10 gratitude items.'
                            : null;
                      },
                      onSaved: (value) => gratitudeText = value ?? '',
                    ),
                    DropdownButtonFormField<JournalPrompt>(
                      initialValue: selectedPrompt,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Guided reflection prompt',
                      ),
                      items: [
                        const DropdownMenuItem<JournalPrompt>(
                          value: null,
                          child: Text('Choose a prompt (optional)'),
                        ),
                        for (final prompt in JournalPrompt.values)
                          DropdownMenuItem(
                            value: prompt,
                            child: Text(
                              prompt.text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => setDialogState(
                        () => selectedPrompt = value,
                      ),
                    ),
                    TextFormField(
                      initialValue: promptText,
                      maxLines: 2,
                      maxLength: 500,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: 'Reflection (optional)',
                        hintText:
                            selectedPrompt?.text ?? 'What stood out today?',
                      ),
                      onSaved: (value) => promptText = value ?? '',
                    ),
                    TextFormField(
                      initialValue: notesText,
                      maxLines: 2,
                      maxLength: 1000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Private note (optional)',
                      ),
                      onSaved: (value) => notesText = value ?? '',
                    ),
                    Text(
                      'Your journal stays on this device.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                formKey.currentState!.save();
                final entry = MoodEntry(
                  id: existing?.id ??
                      DateTime.now().microsecondsSinceEpoch.toString(),
                  date: existing?.date ?? DateTime.now(),
                  mood: mood,
                  energy: energy,
                  gratitudeList: gratitudeText
                      .split('\n')
                      .map((item) => item.trim())
                      .where((item) => item.isNotEmpty)
                      .toList(),
                  promptTitle: selectedPrompt?.text,
                  promptResponse: _optionalText(promptText),
                  prayerQuality: prayerQuality,
                  focusQuality: focusQuality,
                  notes: _optionalText(notesText),
                );
                try {
                  await tracker.addEntry(entry);
                  if (!dialogContext.mounted || !context.mounted) return;
                  Navigator.pop(dialogContext);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        existing == null
                            ? 'Today’s check-in saved.'
                            : 'Check-in updated.',
                      ),
                    ),
                  );
                } catch (error) {
                  if (!dialogContext.mounted || !context.mounted) return;
                  messenger.showSnackBar(
                    SnackBar(content: Text('Could not save check-in: $error')),
                  );
                }
              },
              child: Text(existing == null ? 'Save check-in' : 'Save changes'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteEntry(BuildContext context, MoodEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete check-in?'),
        content: const Text('This journal entry will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<MoodTracker>().deleteEntry(entry.id);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete check-in: $error')),
      );
    }
  }

  String? _optionalText(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }
}

class _MoodOverview extends StatelessWidget {
  const _MoodOverview({required this.tracker});

  final MoodTracker tracker;

  @override
  Widget build(BuildContext context) {
    final week = tracker
        .getWeeklyMoodEnergy()
        .values
        .where((value) => value.mood > 0)
        .toList();
    final averageMood = week.isEmpty
        ? null
        : week.fold<int>(0, (total, value) => total + value.mood) / week.length;
    final averageEnergy = week.isEmpty
        ? null
        : week.fold<int>(0, (total, value) => total + value.energy) /
            week.length;

    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _OverviewValue(
                label: 'Check-in streak',
                value: '${tracker.getCurrentStreak()} days',
                icon: Icons.local_fire_department_outlined,
              ),
            ),
            Expanded(
              child: _OverviewValue(
                label: '7-day mood avg.',
                value: averageMood?.toStringAsFixed(1) ?? '—',
                icon: Icons.mood_outlined,
              ),
            ),
            Expanded(
              child: _OverviewValue(
                label: '7-day energy avg.',
                value: averageEnergy?.toStringAsFixed(1) ?? '—',
                icon: Icons.bolt_outlined,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewValue extends StatelessWidget {
  const _OverviewValue({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.titleMedium),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _MoodEntryTile extends StatelessWidget {
  const _MoodEntryTile({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });

  final MoodEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final mood = MoodLevel.values.firstWhere(
      (level) => level.value == entry.mood,
      orElse: () => MoodLevel.neutral,
    );
    final details = <String>[
      'Energy ${entry.energy}/5',
      if (entry.gratitudeList.isNotEmpty)
        'Grateful for ${entry.gratitudeList.first}',
      if (entry.promptResponse?.isNotEmpty == true)
        '${entry.promptTitle ?? 'Reflection'}: ${entry.promptResponse}',
      if (entry.notes?.isNotEmpty == true) entry.notes!,
    ];

    return Card(
      child: ListTile(
        onTap: onEdit,
        leading: Text(mood.emoji, style: const TextStyle(fontSize: 28)),
        title: Text(
          '${mood.label} · ${DateFormat.yMMMd().format(entry.date.toLocal())}',
        ),
        subtitle: Text(
          details.join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Journal entry actions',
          onSelected: (action) => action == 'edit' ? onEdit() : onDelete(),
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }
}

class _MoodTrendChart extends StatelessWidget {
  const _MoodTrendChart({
    required this.entries,
    required this.start,
    required this.days,
    required this.title,
  });

  final List<MoodEntry> entries;
  final DateTime start;
  final int days;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Wrap(
              spacing: 16,
              children: [
                _ChartLegend(color: colors.primary, label: 'Mood'),
                _ChartLegend(color: colors.tertiary, label: 'Energy'),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 112,
              width: double.infinity,
              child: entries.isEmpty
                  ? const Center(
                      child: Text('Complete a check-in to see your trend.'),
                    )
                  : CustomPaint(
                      painter: _MoodChartPainter(
                        entries: entries,
                        start: start,
                        days: days,
                        moodColor: colors.primary,
                        energyColor: colors.tertiary,
                        gridColor: colors.outlineVariant,
                        labelColor: colors.onSurfaceVariant,
                        textDirection: Directionality.of(context),
                      ),
                      child: const SizedBox.expand(),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}

class _MoodChartPainter extends CustomPainter {
  _MoodChartPainter({
    required this.entries,
    required this.start,
    required this.days,
    required this.moodColor,
    required this.energyColor,
    required this.gridColor,
    required this.labelColor,
    required this.textDirection,
  });

  final List<MoodEntry> entries;
  final DateTime start;
  final int days;
  final Color moodColor;
  final Color energyColor;
  final Color gridColor;
  final Color labelColor;
  final ui.TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 22.0;
    const right = 6.0;
    const top = 7.0;
    const bottom = 22.0;
    final chartWidth = math.max(0.0, size.width - left - right);
    final chartHeight = math.max(0.0, size.height - top - bottom);
    if (chartWidth == 0 || chartHeight == 0 || days <= 0) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final labelPaint = TextPainter(textDirection: textDirection);
    for (var rating = 1; rating <= 5; rating += 2) {
      final y = top + chartHeight * (5 - rating) / 4;
      canvas.drawLine(
          Offset(left, y), Offset(size.width - right, y), gridPaint);
      labelPaint.text = TextSpan(
        text: '$rating',
        style: TextStyle(color: labelColor, fontSize: 10),
      );
      labelPaint.layout();
      labelPaint.paint(canvas, Offset(0, y - labelPaint.height / 2));
    }

    final moodByDay = <int, MoodEntry>{};
    for (final entry in entries) {
      final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
      final index = DateTime.utc(day.year, day.month, day.day)
          .difference(DateTime.utc(start.year, start.month, start.day))
          .inDays;
      if (index >= 0 && index < days) moodByDay[index] = entry;
    }
    _drawSeries(
      canvas,
      moodByDay,
      (entry) => entry.mood,
      moodColor,
      left,
      top,
      chartWidth,
      chartHeight,
    );
    _drawSeries(
      canvas,
      moodByDay,
      (entry) => entry.energy,
      energyColor,
      left,
      top,
      chartWidth,
      chartHeight,
    );

    final labelIndices = <int>{0, days ~/ 2, days - 1}.toList();
    for (final index in labelIndices) {
      final date = DateTime(start.year, start.month, start.day + index);
      labelPaint.text = TextSpan(
        text: DateFormat.Md().format(date),
        style: TextStyle(color: labelColor, fontSize: 10),
      );
      labelPaint.layout();
      final x = left +
          (days == 1 ? 0 : chartWidth * index / (days - 1)) -
          labelPaint.width / 2;
      labelPaint.paint(
        canvas,
        Offset(x.clamp(left, size.width - right - labelPaint.width),
            size.height - labelPaint.height),
      );
    }
  }

  void _drawSeries(
    Canvas canvas,
    Map<int, MoodEntry> entriesByDay,
    int Function(MoodEntry) valueOf,
    Color color,
    double left,
    double top,
    double width,
    double height,
  ) {
    final points = <Offset>[];
    for (var index = 0; index < days; index++) {
      final entry = entriesByDay[index];
      if (entry == null) continue;
      points.add(
        Offset(
          left + (days == 1 ? 0 : width * index / (days - 1)),
          top + height * (5 - valueOf(entry)) / 4,
        ),
      );
    }
    if (points.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    if (points.length > 1) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
    final pointPaint = Paint()..color = color;
    for (final point in points) {
      canvas.drawCircle(point, 3, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MoodChartPainter oldDelegate) =>
      oldDelegate.entries != entries ||
      oldDelegate.start != start ||
      oldDelegate.days != days ||
      oldDelegate.moodColor != moodColor ||
      oldDelegate.energyColor != energyColor;
}

class _RatingSelector extends StatelessWidget {
  const _RatingSelector({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label  $value/5'),
          Slider(
            value: value.toDouble(),
            min: 1,
            max: 5,
            divisions: 4,
            label: '$value',
            onChanged: (next) => onChanged(next.round()),
          ),
        ],
      ),
    );
  }
}

class _MoodEmptyState extends StatelessWidget {
  const _MoodEmptyState({
    required this.hasHistory,
    required this.rangeLabel,
    required this.onCheckIn,
  });

  final bool hasHistory;
  final String rangeLabel;
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.self_improvement_outlined, size: 52),
            const SizedBox(height: 12),
            Text(
              hasHistory
                  ? 'No entries in $rangeLabel'
                  : 'Make space to check in',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              hasHistory
                  ? 'Try another date range to view earlier check-ins.'
                  : 'A short reflection can help you notice patterns.',
              textAlign: TextAlign.center,
            ),
            if (!hasHistory) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: onCheckIn,
                child: const Text('Add today’s check-in'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TrackerLoadError extends StatelessWidget {
  const _TrackerLoadError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 44),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => onRetry(),
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
}
