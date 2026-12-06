import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;
import '../domain/screen_time_log.dart';
import '../trackers/screen_time_tracker.dart';

enum ScreenTimeHistoryRange {
  sevenDays('7 days', 7),
  thirtyDays('30 days', 30),
  all('All history', null);

  const ScreenTimeHistoryRange(this.label, this.days);
  final String label;
  final int? days;
}

class ScreenTimePage extends StatefulWidget {
  const ScreenTimePage({super.key});

  @override
  State<ScreenTimePage> createState() => _ScreenTimePageState();
}

class _ScreenTimePageState extends State<ScreenTimePage> {
  ScreenTimeHistoryRange _range = ScreenTimeHistoryRange.sevenDays;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<ScreenTimeTracker>(
        builder: (context, tracker, child) {
          if (!tracker.isInitialized) {
            if (tracker.initializationError != null) {
              return _ScreenTimeLoadError(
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
          final filteredLogs = _range == ScreenTimeHistoryRange.all
              ? tracker.logs
              : tracker.getLogsBetween(start, end);
          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              _ScreenTimeOverview(
                tracker: tracker,
                onEditGoal: () => _editBreakGoal(context, tracker),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SegmentedButton<ScreenTimeHistoryRange>(
                  segments: [
                    for (final range in ScreenTimeHistoryRange.values)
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
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: _ScreenBreakChart(
                  tracker: tracker,
                ),
              ),
              if (filteredLogs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: _ScreenTimeEmptyState(
                    hasHistory: tracker.logs.isNotEmpty,
                    rangeLabel: _range.label,
                    onCheckIn: () => _editLog(context, tracker.getTodaysLog()),
                  ),
                )
              else
                for (final log in filteredLogs)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                    child: _ScreenTimeTile(
                      log: log,
                      onEdit: () => _editLog(context, log),
                      onDelete: () => _deleteLog(context, log),
                    ),
                  ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editLog(
          context,
          context.read<ScreenTimeTracker>().getTodaysLog(),
        ),
        icon: const Icon(Icons.add_task_outlined),
        label: const Text('Log screen break'),
      ),
    );
  }

  Future<void> _editBreakGoal(
    BuildContext context,
    ScreenTimeTracker tracker,
  ) async {
    var goal = tracker.dailyBreakGoal.toDouble();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Daily screen-break goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${goal.round()} breaks per day',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Slider(
                value: goal,
                min: 1,
                max: 24,
                divisions: 23,
                label: '${goal.round()}',
                onChanged: (value) => setDialogState(() => goal = value),
              ),
              const Text(
                'Choose a gentle reminder target. Breaks are logged manually.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await tracker.setDailyBreakGoal(goal.round());
                  if (!dialogContext.mounted || !context.mounted) return;
                  Navigator.pop(dialogContext);
                } catch (error) {
                  if (!dialogContext.mounted || !context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not save goal: $error')),
                  );
                }
              },
              child: const Text('Save goal'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editLog(
    BuildContext context, [
    ScreenTimeLog? existing,
  ]) async {
    final tracker = context.read<ScreenTimeTracker>();
    var phoneFreeMinutes = existing?.phoneFreeMinutes ?? 60;
    var screenBreaks = existing?.screenBreaksCompleted ?? 0;
    var completedItems =
        Set<String>.from(existing?.completedWindDownItems ?? const []);
    if (existing?.windDownCompleted == true && completedItems.isEmpty) {
      completedItems = WindDownItem.values.map((item) => item.name).toSet();
    }
    var detoxLevel = existing?.dopamineDetoxLevel ?? 3;
    var notes = existing?.notes ?? '';
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
              existing == null ? 'Daily wellbeing check-in' : 'Edit check-in'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Phone-free time: ${_formatDuration(phoneFreeMinutes)}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Slider(
                    value: phoneFreeMinutes.toDouble(),
                    min: 0,
                    max: 1440,
                    divisions: 96,
                    label: _formatDuration(phoneFreeMinutes),
                    onChanged: (value) => setDialogState(
                      () => phoneFreeMinutes = value.round(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Screen breaks',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove a screen break',
                        onPressed: screenBreaks == 0
                            ? null
                            : () => setDialogState(() => screenBreaks--),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        '$screenBreaks / ${tracker.dailyBreakGoal}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      IconButton(
                        tooltip: 'Add a screen break',
                        onPressed: screenBreaks >= 24
                            ? null
                            : () => setDialogState(() => screenBreaks++),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  Text(
                    screenBreaks >= tracker.dailyBreakGoal
                        ? 'Daily break goal reached'
                        : '${tracker.dailyBreakGoal - screenBreaks} more to reach your daily goal',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Wind-down routine',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const Text(
                    'Check the steps you completed. Your streak counts when all are done.',
                  ),
                  for (final item in WindDownItem.values)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(item.label),
                      secondary: Icon(item.icon),
                      value: completedItems.contains(item.name),
                      onChanged: (checked) => setDialogState(() {
                        if (checked == true) {
                          completedItems.add(item.name);
                        } else {
                          completedItems.remove(item.name);
                        }
                      }),
                    ),
                  Text(
                    'Wind-down steps: ${completedItems.length}/${WindDownItem.values.length}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    'How intentional was your screen use? $detoxLevel/5',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Slider(
                    value: detoxLevel.toDouble(),
                    min: 1,
                    max: 5,
                    divisions: 4,
                    label: '$detoxLevel/5',
                    onChanged: (value) =>
                        setDialogState(() => detoxLevel = value.round()),
                  ),
                  TextFormField(
                    initialValue: notes,
                    maxLength: 2000,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Reflection (optional)',
                      hintText: 'What helped you disconnect?',
                    ),
                    onChanged: (value) => notes = value,
                  ),
                ],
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
                final log = ScreenTimeLog(
                  id: existing?.id ??
                      DateTime.now().microsecondsSinceEpoch.toString(),
                  date: existing?.date ?? DateTime.now(),
                  phoneFreeMinutes: phoneFreeMinutes,
                  windDownCompleted:
                      completedItems.length == WindDownItem.values.length,
                  dopamineDetoxLevel: detoxLevel,
                  screenBreaksCompleted: screenBreaks,
                  completedWindDownItems: completedItems.toList(),
                  notes: _optionalText(notes),
                );
                try {
                  if (existing == null) {
                    await tracker.addLog(log);
                  } else {
                    await tracker.updateLog(log);
                  }
                  if (!dialogContext.mounted || !context.mounted) return;
                  Navigator.pop(dialogContext);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        existing == null
                            ? 'Screen-time check-in saved.'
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

  Future<void> _deleteLog(BuildContext context, ScreenTimeLog log) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete check-in?'),
        content: const Text('This screen-time entry will be removed.'),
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
      await context.read<ScreenTimeTracker>().deleteLog(log.id);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete check-in: $error')),
      );
    }
  }
}

class _ScreenTimeOverview extends StatelessWidget {
  const _ScreenTimeOverview({
    required this.tracker,
    required this.onEditGoal,
  });

  final ScreenTimeTracker tracker;
  final VoidCallback onEditGoal;

  @override
  Widget build(BuildContext context) {
    final week = tracker
        .getWeeklyPhoneFreeMinutes()
        .values
        .where((minutes) => minutes > 0)
        .toList();
    final average = week.isEmpty
        ? null
        : week.fold<int>(0, (total, minutes) => total + minutes) / week.length;
    final today = tracker.getTodaysLog();

    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.self_improvement_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Daily screen-break goal',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Text(
                  '${today?.screenBreaksCompleted ?? 0}/${tracker.dailyBreakGoal}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  tooltip: 'Change screen-break goal',
                  onPressed: onEditGoal,
                  icon: const Icon(Icons.tune),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Dashed line marks your ${tracker.dailyBreakGoal}-break goal.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _OverviewValue(
                    label: 'Wind-down streak',
                    value: '${tracker.getCurrentStreak()} days',
                    icon: Icons.nightlight_outlined,
                  ),
                ),
                Expanded(
                  child: _OverviewValue(
                    label: '7-day phone-free avg.',
                    value: average == null
                        ? '—'
                        : _formatDuration(average.round()),
                    icon: Icons.spa_outlined,
                  ),
                ),
                Expanded(
                  child: _OverviewValue(
                    label: 'Phone-free today',
                    value: today == null
                        ? '—'
                        : _formatDuration(today.phoneFreeMinutes),
                    icon: Icons.phone_android_outlined,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScreenBreakChart extends StatelessWidget {
  const _ScreenBreakChart({required this.tracker});

  final ScreenTimeTracker tracker;

  @override
  Widget build(BuildContext context) {
    final entries = tracker.getWeeklyScreenBreaks().entries.toList().reversed;
    final average = entries.isEmpty
        ? 0
        : entries.fold<int>(0, (total, entry) => total + entry.value) /
            entries.length;
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Screen breaks · last 7 days',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Text(
                  'avg. ${average.toStringAsFixed(1)} / day',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 108,
              width: double.infinity,
              child: CustomPaint(
                painter: _BreakChartPainter(
                  entries: entries.toList(),
                  goal: tracker.dailyBreakGoal,
                  barColor: colors.primary,
                  goalColor: colors.tertiary,
                  labelColor: colors.onSurfaceVariant,
                  gridColor: colors.outlineVariant,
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

class _BreakChartPainter extends CustomPainter {
  const _BreakChartPainter({
    required this.entries,
    required this.goal,
    required this.barColor,
    required this.goalColor,
    required this.labelColor,
    required this.gridColor,
    required this.textDirection,
  });

  final List<MapEntry<DateTime, int>> entries;
  final int goal;
  final Color barColor;
  final Color goalColor;
  final Color labelColor;
  final Color gridColor;
  final ui.TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 22.0;
    const right = 6.0;
    const top = 7.0;
    const bottom = 22.0;
    final chartWidth = math.max(0.0, size.width - left - right);
    final chartHeight = math.max(0.0, size.height - top - bottom);
    if (chartWidth == 0 || chartHeight == 0 || entries.isEmpty) return;
    final maximum = math
        .max(
          goal,
          entries.fold<int>(
              0, (largest, entry) => math.max(largest, entry.value)),
        )
        .toDouble();
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final labels = TextPainter(textDirection: textDirection);
    for (final ratio in [0.0, 0.5, 1.0]) {
      final y = top + chartHeight * (1 - ratio);
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), grid);
    }

    final goalY = top + chartHeight * (1 - goal / maximum);
    final goalPaint = Paint()
      ..color = goalColor
      ..strokeWidth = 1.5;
    for (var x = left; x < size.width - right; x += 8) {
      canvas.drawLine(
        Offset(x, goalY),
        Offset(math.min(x + 4, size.width - right), goalY),
        goalPaint,
      );
    }

    final slotWidth = chartWidth / entries.length;
    final barPaint = Paint()..color = barColor;
    for (var index = 0; index < entries.length; index++) {
      final value = entries[index].value;
      final barHeight = chartHeight * value / maximum;
      final barWidth = math.min(18.0, slotWidth * 0.55);
      final centerX = left + slotWidth * (index + 0.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(centerX - barWidth / 2, top + chartHeight - barHeight,
              barWidth, barHeight),
          const Radius.circular(3),
        ),
        barPaint,
      );
      labels.text = TextSpan(
        text: DateFormat.E().format(entries[index].key),
        style: TextStyle(color: labelColor, fontSize: 10),
      );
      labels.layout();
      labels.paint(
        canvas,
        Offset(centerX - labels.width / 2, size.height - labels.height),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BreakChartPainter oldDelegate) =>
      oldDelegate.entries != entries ||
      oldDelegate.goal != goal ||
      oldDelegate.barColor != barColor ||
      oldDelegate.goalColor != goalColor;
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
        Text(value, textAlign: TextAlign.center),
        Text(label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _ScreenTimeTile extends StatelessWidget {
  const _ScreenTimeTile({
    required this.log,
    required this.onEdit,
    required this.onDelete,
  });

  final ScreenTimeLog log;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onEdit,
        leading: Icon(
          log.windDownCompleted
              ? Icons.nightlight_round
              : Icons.phone_android_outlined,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(DateFormat.yMMMd().format(log.date.toLocal())),
        subtitle: Text(
          '${log.screenBreaksCompleted} breaks · '
          '${_formatDuration(log.phoneFreeMinutes)} phone-free · '
          'Wind-down ${log.completedWindDownItems.length}/${WindDownItem.values.length} · '
          'Intentional use ${log.dopamineDetoxLevel}/5'
          '${log.notes?.isNotEmpty == true ? ' · ${log.notes}' : ''}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Screen-time entry actions',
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

class _ScreenTimeEmptyState extends StatelessWidget {
  const _ScreenTimeEmptyState({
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
            const Icon(Icons.phonelink_erase_outlined, size: 52),
            const SizedBox(height: 12),
            Text(
              hasHistory
                  ? 'No entries in $rangeLabel'
                  : 'Build a healthier screen rhythm',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              hasHistory
                  ? 'Try another date range to view earlier check-ins.'
                  : 'Log screen breaks and wind-down steps to see what helps.',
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

class _ScreenTimeLoadError extends StatelessWidget {
  const _ScreenTimeLoadError({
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

String _formatDuration(int minutes) {
  final hours = minutes ~/ 60;
  final remaining = minutes % 60;
  if (hours == 0) return '$remaining min';
  if (remaining == 0) return '$hours h';
  return '$hours h $remaining min';
}

String? _optionalText(String value) {
  final text = value.trim();
  return text.isEmpty ? null : text;
}
