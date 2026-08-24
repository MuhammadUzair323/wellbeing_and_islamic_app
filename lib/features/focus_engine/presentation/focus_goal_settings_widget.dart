import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../trackers/focus_session_tracker.dart';

class FocusGoalSettingsWidget extends StatefulWidget {
  const FocusGoalSettingsWidget({super.key});

  @override
  State<FocusGoalSettingsWidget> createState() => _FocusGoalSettingsWidgetState();
}

class _FocusGoalSettingsWidgetState extends State<FocusGoalSettingsWidget> {
  int _goalMinutes = 0;
  final TextEditingController _goalController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadGoal();
  }

  Future<void> _loadGoal() async {
    final tracker = Provider.of<FocusSessionTracker>(context, listen: false);
    setState(() {
      _goalMinutes = tracker.dailyGoal;
      _goalController.text = _goalMinutes.toString();
    });
  }

  Future<void> _saveGoal() async {
    final tracker = Provider.of<FocusSessionTracker>(context, listen: false);
    final goal = int.tryParse(_goalController.text) ?? 0;
    await tracker.setDailyGoal(goal);
    setState(() {
      _goalMinutes = goal;
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Goal set to ${_goalMinutes > 0 ? _goalMinutes : "no goal"} minutes'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Focus Goal',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _goalMinutes > 0 ? Colors.blue.shade100 : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _goalMinutes > 0 ? '$_goalMinutes min' : 'No Goal Set',
                    style: TextStyle(
                      color: _goalMinutes > 0 ? Colors.blue.shade800 : Colors.grey.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _goalController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Daily Goal (minutes)',
                hintText: 'Enter target minutes (0 for no goal)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: _saveGoal,
                  icon: const Icon(Icons.save),
                  label: const Text('Save Goal'),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    _goalController.clear();
                    setState(() {
                      _goalMinutes = 0;
                    });
                  },
                  icon: const Icon(Icons.clear),
                  label: const Text('Clear Goal'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade400,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_goalMinutes > 0)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Goal Progress:',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: 0.5, // Example progress - you could track actual progress
                    backgroundColor: Colors.grey.shade300,
                    color: Colors.blue,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Progress toward daily goal (example: 12/25 min)',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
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