import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/dhikr.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/dhikr_tracker.dart';

class DhikrPage extends StatelessWidget {
  const DhikrPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dhikr & Tasbih')),
      body: Consumer<DhikrTracker>(
        builder: (context, tracker, child) {
          if (!tracker.isInitialized) {
            return const Center(child: CircularProgressIndicator());
          }
          if (tracker.sessions.isEmpty) {
            return SingleChildScrollView(
              child: Column(
                children: [
                  if (tracker.loadError != null)
                    _DhikrLoadNotice(message: tracker.loadError!),
                  _DhikrDailyOverview(tracker: tracker),
                  const SizedBox(height: 16),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        'No Dhikr counters yet. Add one to get started.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
          return Column(
            children: [
              if (tracker.loadError != null)
                _DhikrLoadNotice(message: tracker.loadError!),
              _DhikrDailyOverview(tracker: tracker),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
                  itemCount: tracker.sessions.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final session = tracker.sessions[index];
                    return _DhikrCounterCard(
                      session: session,
                      todayCount: session.countForDate(DateTime.now()),
                      onIncrement: () =>
                          _run(context, () => tracker.increment(session.id)),
                      onEdit: () => _editSession(context, tracker, session),
                      onReset: () => _resetCounter(context, tracker, session),
                      onDelete: () => _deleteSession(context, tracker, session),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editSession(context, context.read<DhikrTracker>()),
        icon: const Icon(Icons.add),
        label: const Text('New counter'),
      ),
    );
  }

  Future<void> _editSession(
    BuildContext context,
    DhikrTracker tracker, [
    DhikrSession? existing,
  ]) async {
    final formKey = GlobalKey<FormState>();
    var name = existing?.name ?? '';
    var goalText = (existing?.goal ?? 33).toString();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? 'New Dhikr counter' : 'Edit counter'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: name,
                autofocus: true,
                maxLength: 60,
                decoration: const InputDecoration(labelText: 'Name'),
                onChanged: (value) => name = value,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a name.'
                    : null,
              ),
              TextFormField(
                initialValue: goalText,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Daily target',
                  helperText: 'Choose a personal target from 1 to 10,000.',
                ),
                onChanged: (value) => goalText = value,
                validator: (value) {
                  final goal = int.tryParse(value ?? '');
                  return goal == null || goal < 1 || goal > 10000
                      ? 'Enter a target between 1 and 10,000.'
                      : null;
                },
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
              final session = DhikrSession(
                id: existing?.id ??
                    'dhikr_${DateTime.now().microsecondsSinceEpoch}',
                name: name.trim(),
                count: existing?.count ?? 0,
                goal: int.parse(goalText),
                updatedAt: DateTime.now(),
                dailyCounts: existing?.dailyCounts ?? const {},
              );
              try {
                if (existing == null) {
                  await tracker.addSession(session);
                } else {
                  await tracker.updateSession(session);
                }
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
              } catch (error) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text('Could not save counter: $error')),
                );
              }
            },
            child: Text(existing == null ? 'Create' : 'Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _resetCounter(
    BuildContext context,
    DhikrTracker tracker,
    DhikrSession session,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset counter?'),
        content: const Text(
          'The visible counter will return to zero. Your daily history is retained.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) return;
    await _run(context, () => tracker.reset(session.id));
  }

  Future<void> _deleteSession(
    BuildContext context,
    DhikrTracker tracker,
    DhikrSession session,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete counter?'),
        content:
            Text('“${session.name}” and its local history will be removed.'),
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
    if (!context.mounted || confirmed != true) return;
    await _run(context, () => tracker.deleteSession(session.id));
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update counter: $error')),
      );
    }
  }
}

class _DhikrCounterCard extends StatelessWidget {
  const _DhikrCounterCard({
    required this.session,
    required this.todayCount,
    required this.onIncrement,
    required this.onEdit,
    required this.onReset,
    required this.onDelete,
  });

  final DhikrSession session;
  final int todayCount;
  final VoidCallback onIncrement;
  final VoidCallback onEdit;
  final VoidCallback onReset;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final goalReached = todayCount >= session.goal;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    session.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Counter actions',
                  onSelected: (action) {
                    if (action == 'edit') onEdit();
                    if (action == 'reset') onReset();
                    if (action == 'delete') onDelete();
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit target')),
                    PopupMenuItem(value: 'reset', child: Text('Reset count')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$todayCount / ${session.goal} today',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: (todayCount / session.goal).clamp(0, 1),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        goalReached
                            ? 'Daily target reached'
                            : 'Counter total: ${session.count}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                IconButton.filledTonal(
                  tooltip: 'Add one ${session.name}',
                  onPressed: onIncrement,
                  icon: const Icon(Icons.add),
                  iconSize: 32,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DhikrDailyOverview extends StatelessWidget {
  const _DhikrDailyOverview({required this.tracker});

  final DhikrTracker tracker;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final recent = tracker.getRecentDailyCounts();
    final peak = recent.values.fold<int>(
      1,
      (maximum, count) => count > maximum ? count : maximum,
    );
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Today’s remembrance',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              '${tracker.getCountForDate(today)} recitations · '
              '${tracker.getGoalsMetForDate(today)} counter goals reached',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final entry in recent.entries)
                    Expanded(
                      child: Semantics(
                        label: '${entry.key.month}/${entry.key.day}: '
                            '${entry.value} recitations',
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Container(
                            height:
                                entry.value == 0 ? 3 : 34 * entry.value / peak,
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .tertiary
                                  .withValues(
                                    alpha: entry.value == 0 ? 0.25 : 0.85,
                                  ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Daily recitations · last 7 days',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _DhikrLoadNotice extends StatelessWidget {
  const _DhikrLoadNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: ListTile(
        leading: const Icon(Icons.warning_amber_outlined),
        title: const Text('Counter data notice'),
        subtitle: Text(message),
      ),
    );
  }
}
