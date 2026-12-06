import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../domain/routine_habit.dart';
import '../trackers/routine_tracker.dart';

class RoutinePage extends StatefulWidget {
  const RoutinePage({super.key});

  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> {
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<RoutineTracker>(
        builder: (context, tracker, child) {
          if (!tracker.isInitialized) {
            if (tracker.initializationError != null) {
              return _RoutineLoadError(
                message: tracker.initializationError!,
                onRetry: tracker.initialize,
              );
            }
            return const Center(child: CircularProgressIndicator());
          }
          final activeHabits = tracker.getScheduledHabitCountForDate(
            _selectedDate,
          );
          final completed = tracker.getCompletedCountForDate(_selectedDate);
          return Column(
            children: [
              _RoutineDateHeader(
                selectedDate: _selectedDate,
                completed: completed,
                scheduled: activeHabits,
                weeklyProgress: tracker.getWeeklyCompletionRate(),
                getScheduledCount: tracker.getScheduledHabitCountForDate,
                onPrevious: () => setState(
                  () => _selectedDate = DateTime(
                    _selectedDate.year,
                    _selectedDate.month,
                    _selectedDate.day - 1,
                  ),
                ),
                onNext: () => setState(
                  () => _selectedDate = DateTime(
                    _selectedDate.year,
                    _selectedDate.month,
                    _selectedDate.day + 1,
                  ),
                ),
                onToday: () => setState(() => _selectedDate = DateTime.now()),
                onPickDate: () => _pickDate(context),
              ),
              Expanded(
                child: tracker.routines.isEmpty
                    ? const Center(
                        child: Text('Create a routine to get started.'))
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
                        children: [
                          for (final routine in tracker.routines)
                            _RoutineCard(
                              routine: routine,
                              tracker: tracker,
                              selectedDate: _selectedDate,
                              onEdit: () => _editRoutine(context, routine),
                              onDelete: () => _deleteRoutine(context, routine),
                              onAddHabit: () => _addHabit(context, routine),
                              onEditHabit: (habit) =>
                                  _configureHabit(context, routine, habit),
                              onDeleteHabit: (habit) =>
                                  _deleteHabit(context, routine, habit),
                            ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addRoutine(context),
        icon: const Icon(Icons.add),
        label: const Text('New routine'),
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected == null || !mounted) return;
    setState(() => _selectedDate = selected);
  }

  Future<void> _addRoutine(BuildContext context) async {
    var name = '';
    var habitTitle = '';
    final formKey = GlobalKey<FormState>();
    final tracker = context.read<RoutineTracker>();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Create a routine'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: name,
                autofocus: true,
                maxLength: 50,
                decoration: const InputDecoration(labelText: 'Routine name'),
                validator: _requiredText,
                onSaved: (value) => name = value!.trim(),
              ),
              TextFormField(
                initialValue: habitTitle,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'First habit',
                  hintText: 'Read for 10 minutes',
                ),
                validator: _requiredText,
                onSaved: (value) => habitTitle = value!.trim(),
              ),
            ],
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
              final id = DateTime.now().microsecondsSinceEpoch.toString();
              try {
                await tracker.addRoutine(
                  Routine(
                    id: 'routine_$id',
                    name: name,
                    habits: [
                      Habit(
                        id: 'habit_$id',
                        title: habitTitle,
                        icon: Icons.check_circle_outline,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                );
                if (!dialogContext.mounted || !context.mounted) return;
                Navigator.pop(dialogContext);
              } catch (error) {
                if (!dialogContext.mounted || !context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Could not create routine: $error')),
                );
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _editRoutine(BuildContext context, Routine routine) async {
    var name = routine.name;
    final formKey = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename routine'),
        content: Form(
          key: formKey,
          child: TextFormField(
            initialValue: name,
            autofocus: true,
            maxLength: 50,
            decoration: const InputDecoration(labelText: 'Routine name'),
            validator: _requiredText,
            onSaved: (value) => name = value!.trim(),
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
              try {
                await context.read<RoutineTracker>().updateRoutine(
                      routine.copyWith(name: name),
                    );
                if (!dialogContext.mounted || !context.mounted) return;
                Navigator.pop(dialogContext);
              } catch (error) {
                if (!dialogContext.mounted || !context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Could not update routine: $error')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _addHabit(BuildContext context, Routine routine) async {
    await _configureHabit(context, routine);
  }

  Future<void> _configureHabit(
    BuildContext context,
    Routine routine, [
    Habit? existing,
  ]) async {
    final formKey = GlobalKey<FormState>();
    var title = existing?.title ?? '';
    var target = existing?.targetCount.toString() ?? '1';
    var unit = existing?.unit ?? 'times';
    var selectedDays =
        Set<int>.from(existing?.weekdays ?? [1, 2, 3, 4, 5, 6, 7]);
    var isMorning = existing?.isMorning ?? true;
    var scheduleError = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null
              ? 'Add a habit to ${routine.name}'
              : 'Edit ${existing.title}'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      initialValue: title,
                      maxLength: 60,
                      decoration:
                          const InputDecoration(labelText: 'Habit name'),
                      validator: _requiredText,
                      onSaved: (value) => title = value!.trim(),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            initialValue: target,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Target'),
                            validator: (value) {
                              final parsed = int.tryParse(value ?? '');
                              return parsed == null ||
                                      parsed < 1 ||
                                      parsed > 10000
                                  ? 'Use 1–10000.'
                                  : null;
                            },
                            onSaved: (value) => target = value!.trim(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            initialValue: unit,
                            maxLength: 20,
                            decoration:
                                const InputDecoration(labelText: 'Unit'),
                            validator: _requiredText,
                            onSaved: (value) => unit = value!.trim(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text('When do you plan to do this?'),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      children: [
                        for (var day = 1; day <= 7; day++)
                          FilterChip(
                            label: Text(_weekdayLabel(day)),
                            selected: selectedDays.contains(day),
                            onSelected: (selected) => setDialogState(() {
                              if (selected) {
                                selectedDays.add(day);
                              } else {
                                selectedDays.remove(day);
                              }
                              scheduleError = false;
                            }),
                          ),
                      ],
                    ),
                    if (scheduleError)
                      Text(
                        'Choose at least one day.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    const SizedBox(height: 8),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: true, label: Text('Morning')),
                        ButtonSegment(value: false, label: Text('Evening')),
                      ],
                      selected: {isMorning},
                      onSelectionChanged: (selected) =>
                          setDialogState(() => isMorning = selected.first),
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
                if (selectedDays.isEmpty) {
                  setDialogState(() => scheduleError = true);
                  return;
                }
                formKey.currentState!.save();
                final id = DateTime.now().microsecondsSinceEpoch.toString();
                final habit = Habit(
                  id: existing?.id ?? 'habit_$id',
                  title: title,
                  icon: existing?.icon ?? Icons.check_circle_outline,
                  color:
                      existing?.color ?? Theme.of(context).colorScheme.primary,
                  targetCount: int.parse(target),
                  unit: unit,
                  isMorning: isMorning,
                  order: existing?.order ?? routine.habits.length,
                  weekdays: selectedDays.toList()..sort(),
                );
                final habits = [...routine.habits];
                if (existing == null) {
                  habits.add(habit);
                } else {
                  final index =
                      habits.indexWhere((item) => item.id == existing.id);
                  if (index != -1) habits[index] = habit;
                }
                try {
                  await context.read<RoutineTracker>().updateRoutine(
                        routine.copyWith(habits: habits),
                      );
                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                } catch (error) {
                  if (!dialogContext.mounted || !context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not save habit: $error')),
                  );
                }
              },
              child: Text(existing == null ? 'Add habit' : 'Save habit'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteHabit(
    BuildContext context,
    Routine routine,
    Habit habit,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove habit?'),
        content: Text(
          '“${habit.title}” will be removed from this routine. Past progress is kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<RoutineTracker>().deleteHabit(routine.id, habit.id);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not remove habit: $error')),
      );
    }
  }

  Future<void> _deleteRoutine(BuildContext context, Routine routine) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete routine?'),
        content: Text(
          '“${routine.name}” will be removed. Existing completion history is kept.',
        ),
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
      await context.read<RoutineTracker>().deleteRoutine(routine.id);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete routine: $error')),
      );
    }
  }

  String? _requiredText(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;

  String _weekdayLabel(int day) =>
      const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'][day - 1];
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({
    required this.routine,
    required this.tracker,
    required this.selectedDate,
    required this.onEdit,
    required this.onDelete,
    required this.onAddHabit,
    required this.onEditHabit,
    required this.onDeleteHabit,
  });

  final Routine routine;
  final RoutineTracker tracker;
  final DateTime selectedDate;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAddHabit;
  final ValueChanged<Habit> onEditHabit;
  final ValueChanged<Habit> onDeleteHabit;

  @override
  Widget build(BuildContext context) {
    final progress = tracker.getProgressForDate(selectedDate);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          ListTile(
            title: Text(routine.name),
            leading: Icon(
              routine.isActive
                  ? Icons.wb_sunny_outlined
                  : Icons.pause_circle_outline,
              color: Theme.of(context).colorScheme.primary,
            ),
            trailing: PopupMenuButton<String>(
              tooltip: 'Routine actions',
              onSelected: (action) {
                if (action == 'rename') onEdit();
                if (action == 'add') onAddHabit();
                if (action == 'delete') onDelete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'rename', child: Text('Rename')),
                PopupMenuItem(value: 'add', child: Text('Add habit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ),
          SwitchListTile(
            dense: true,
            title: const Text('Include in daily progress'),
            value: routine.isActive,
            onChanged: (value) => _toggleActive(context, value),
          ),
          for (final habit in [
            ...routine.habits
          ]..sort((first, second) => first.order.compareTo(second.order)))
            _HabitProgressTile(
              habit: habit,
              count: progress[habit.id] ?? 0,
              enabled: routine.isActive &&
                  habit.weekdays.contains(selectedDate.weekday),
              onChanged: (delta) =>
                  _changeCount(context, habit, delta, selectedDate),
              onEdit: () => onEditHabit(habit),
              onDelete: () => onDeleteHabit(habit),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Future<void> _toggleActive(BuildContext context, bool value) async {
    try {
      await tracker.updateRoutine(routine.copyWith(isActive: value));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update routine: $error')),
      );
    }
  }

  Future<void> _changeCount(
    BuildContext context,
    Habit habit,
    int delta,
    DateTime date,
  ) async {
    final existing = tracker.getLogForDate(habit.id, date);
    final nextCount = ((existing?.count ?? 0) + delta).clamp(0, 10000);
    try {
      await tracker.logHabit(
        HabitLog(
          id: existing?.id ??
              '${habit.id}_${date.year}-${date.month}-${date.day}',
          habitId: habit.id,
          date: date,
          count: nextCount,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update habit: $error')),
      );
    }
  }
}

class _HabitProgressTile extends StatelessWidget {
  const _HabitProgressTile({
    required this.habit,
    required this.count,
    required this.enabled,
    required this.onChanged,
    required this.onEdit,
    required this.onDelete,
  });

  final Habit habit;
  final int count;
  final bool enabled;
  final ValueChanged<int> onChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isComplete = count >= habit.targetCount;
    return ListTile(
      dense: true,
      leading: Icon(habit.icon, color: habit.color),
      title: Text(habit.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinearProgressIndicator(
            value: (count / habit.targetCount).clamp(0, 1),
            color: isComplete ? Theme.of(context).colorScheme.primary : null,
          ),
          if (!enabled)
            const Padding(
              padding: EdgeInsets.only(top: 3),
              child: Text('Not scheduled for this day'),
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Decrease ${habit.title}',
            onPressed: !enabled || count == 0 ? null : () => onChanged(-1),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('$count/${habit.targetCount}'),
          IconButton(
            tooltip: 'Increase ${habit.title}',
            onPressed: !enabled || count >= 10000 ? null : () => onChanged(1),
            icon: const Icon(Icons.add_circle_outline),
          ),
          PopupMenuButton<String>(
            tooltip: 'Habit actions',
            onSelected: (action) => action == 'edit' ? onEdit() : onDelete(),
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit plan')),
              PopupMenuItem(value: 'delete', child: Text('Remove habit')),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoutineDateHeader extends StatelessWidget {
  const _RoutineDateHeader({
    required this.selectedDate,
    required this.completed,
    required this.scheduled,
    required this.weeklyProgress,
    required this.getScheduledCount,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
    required this.onPickDate,
  });

  final DateTime selectedDate;
  final int completed;
  final int scheduled;
  final Map<DateTime, int> weeklyProgress;
  final int Function(DateTime) getScheduledCount;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isToday = DateUtils.isSameDay(selectedDate, DateTime.now());
    final week = weeklyProgress.entries.toList().reversed.toList();
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous day',
                  onPressed: onPrevious,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: onPickDate,
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(
                      DateFormat.yMMMMEEEEd().format(selectedDate),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next day',
                  onPressed: isToday ? null : onNext,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    scheduled == 0
                        ? 'No habits planned for this day'
                        : '$completed of $scheduled habits complete',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (!isToday)
                  TextButton(onPressed: onToday, child: const Text('Today')),
                if (scheduled > 0)
                  SizedBox(
                    width: 42,
                    height: 42,
                    child: CircularProgressIndicator(
                      value: completed / scheduled,
                      strokeWidth: 5,
                      backgroundColor: colors.surfaceContainerHighest,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 64,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in week)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: getScheduledCount(day.key) == 0
                                      ? 0
                                      : (day.value / getScheduledCount(day.key))
                                          .clamp(0.06, 1.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: DateUtils.isSameDay(
                                              day.key, selectedDate)
                                          ? colors.primary
                                          : colors.primaryContainer,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat.E().format(day.key),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutineLoadError extends StatelessWidget {
  const _RoutineLoadError({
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
