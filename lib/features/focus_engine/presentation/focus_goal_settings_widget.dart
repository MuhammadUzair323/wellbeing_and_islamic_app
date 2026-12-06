import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../trackers/focus_session_tracker.dart';

class FocusGoalSettingsWidget extends StatefulWidget {
  const FocusGoalSettingsWidget({super.key});

  @override
  State<FocusGoalSettingsWidget> createState() =>
      _FocusGoalSettingsWidgetState();
}

class _FocusGoalSettingsWidgetState extends State<FocusGoalSettingsWidget> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _goalController = TextEditingController();
  bool _controllerInitialized = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _goalController.dispose();
    super.dispose();
  }

  Future<void> _saveGoal(FocusSessionTracker tracker) async {
    if (!_formKey.currentState!.validate()) return;
    final goal = int.parse(_goalController.text);
    setState(() => _isSaving = true);
    try {
      await tracker.setDailyGoal(goal);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            goal == 0 ? 'Daily focus goal cleared.' : 'Daily goal saved.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save focus goal: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FocusSessionTracker>(
      builder: (context, tracker, child) {
        if (tracker.isInitialized && !_controllerInitialized) {
          _goalController.text = tracker.dailyGoal.toString();
          _controllerInitialized = true;
        }
        final goal = tracker.dailyGoal;
        final minutesToday = tracker.getTotalMinutesForDate(DateTime.now());
        final progress =
            goal == 0 ? 0.0 : (minutesToday / goal).clamp(0.0, 1.0);

        return Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Focus Goal',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Chip(
                        label: Text(
                          goal > 0 ? '$goal min' : 'No goal set',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _goalController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Daily goal (minutes)',
                      helperText:
                          'Enter 0 to turn the goal off (maximum 1,440).',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final minutes = int.tryParse(value ?? '');
                      return minutes == null || minutes < 0 || minutes > 1440
                          ? 'Enter a value from 0 to 1,440.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed:
                              _isSaving ? null : () => _saveGoal(tracker),
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: const Text('Save goal'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: _isSaving
                            ? null
                            : () {
                                _goalController.text = '0';
                                _saveGoal(tracker);
                              },
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                  if (goal > 0) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Today: $minutesToday of $goal focus minutes',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
