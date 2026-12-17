import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../domain/islamic_models.dart';
import '../trackers/fasting_tracker.dart';

class SunnahFastingPage extends StatefulWidget {
  const SunnahFastingPage({super.key});

  @override
  State<SunnahFastingPage> createState() => _SunnahFastingPageState();
}

class _SunnahFastingPageState extends State<SunnahFastingPage> {
  late FastingTracker _fastingTracker;

  @override
  void initState() {
    super.initState();
    _fastingTracker = Provider.of<FastingTracker>(context, listen: false);
  }

  Future<void> _saveFastingLog({
    FastingLog? existing,
    required FastingType type,
    required bool completed,
    required String notes,
  }) async {
    final log = FastingLog(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      date: existing?.date ?? DateTime.now(),
      type: type,
      isCompleted: completed,
      notes: notes.trim(),
    );
    try {
      if (existing == null) {
        await _fastingTracker.addFastingLog(log);
      } else {
        await _fastingTracker.updateFastingLog(log);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              existing == null ? 'Fasting log added.' : 'Fasting log updated.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save fasting log: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tracker = Provider.of<FastingTracker>(context);
    if (!tracker.isInitialized) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sunnah Fasting Tracker')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final fastingLogs = tracker.fastingLogs;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sunnah Fasting Tracker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add fasting log',
            onPressed: () => _showFastingLogDialog(),
          ),
        ],
      ),
      body: Column(
        children: [
          if (tracker.loadError != null)
            _FastingLoadNotice(message: tracker.loadError!),
          _buildSummaryCard(),
          Expanded(
            child: fastingLogs.isEmpty
                ? SingleChildScrollView(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          'No fasting logs yet. Add your first!',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: fastingLogs.length,
                    itemBuilder: (context, index) {
                      final log = fastingLogs[index];
                      return _buildFastingLogCard(log);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final totalFasts = _fastingTracker.getTotalFastsCompleted();
    final month = DateTime.now();
    final plannedBreakdown = _fastingTracker.getMonthlyBreakdown(month);
    final completedBreakdown =
        _fastingTracker.getCompletedMonthlyBreakdown(month);
    final monthLogs = _fastingTracker.getFastsForMonth(month);
    final completedThisMonth = monthLogs.where((log) => log.isCompleted).length;

    return Card(
      margin: const EdgeInsets.all(8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total Completed Fasts: $totalFasts',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              '$completedThisMonth completed of ${monthLogs.length} logged this month',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 4.0,
              children: plannedBreakdown.entries.map((entry) {
                final completed = completedBreakdown[entry.key] ?? 0;
                if (entry.value == 0) return const SizedBox.shrink();
                return Chip(
                  label: Text(
                    '${entry.key.displayName}: $completed / ${entry.value}',
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 4),
            Text(
              'Monthly counts show completed fasts over all recorded fasts.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFastingLogCard(FastingLog log) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: ListTile(
        title: Text(log.type.displayName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(log.date.toLocal().toString().split(' ')[0]),
            if (log.notes.isNotEmpty) Text(log.notes),
          ],
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Fasting log actions',
          onSelected: (action) {
            if (action == 'edit') {
              _showFastingLogDialog(existing: log);
            } else if (action == 'delete') {
              _deleteFastingLog(log);
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
          child: Icon(
            log.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
            color: log.isCompleted ? Colors.green : Colors.grey,
          ),
        ),
      ),
    );
  }

  Future<void> _deleteFastingLog(FastingLog log) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete fasting log?'),
        content: const Text('This fasting entry will be removed.'),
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
    if (confirmed != true) return;
    try {
      await _fastingTracker.deleteFastingLog(log.id);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete fasting log: $error')),
      );
    }
  }

  Future<void> _showFastingLogDialog({FastingLog? existing}) async {
    final formKey = GlobalKey<FormState>();
    var selectedType = existing?.type;
    var completed = existing?.isCompleted ?? true;
    var notes = existing?.notes ?? '';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title:
              Text(existing == null ? 'Add Fasting Log' : 'Edit Fasting Log'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<FastingType>(
                    initialValue: selectedType,
                    decoration:
                        const InputDecoration(labelText: 'Type of fast'),
                    items: FastingType.values.map((type) {
                      return DropdownMenuItem(
                        value: type,
                        child: Text(type.displayName),
                      );
                    }).toList(),
                    onChanged: (value) =>
                        setDialogState(() => selectedType = value),
                    validator: (value) =>
                        value == null ? 'Please select a type.' : null,
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Completed'),
                    value: completed,
                    onChanged: (value) =>
                        setDialogState(() => completed = value ?? false),
                  ),
                  TextFormField(
                    initialValue: notes,
                    decoration:
                        const InputDecoration(labelText: 'Notes (optional)'),
                    maxLines: 3,
                    maxLength: 300,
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
                if (!formKey.currentState!.validate() || selectedType == null) {
                  return;
                }
                await _saveFastingLog(
                  existing: existing,
                  type: selectedType!,
                  completed: completed,
                  notes: notes,
                );
              },
              child: Text(existing == null ? 'Add log' : 'Save changes'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FastingLoadNotice extends StatelessWidget {
  const _FastingLoadNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: ListTile(
        leading: const Icon(Icons.warning_amber_outlined),
        title: const Text('Fasting history notice'),
        subtitle: Text(message),
      ),
    );
  }
}
