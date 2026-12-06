import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../domain/focus_session.dart';
import '../trackers/focus_session_tracker.dart';
import 'widgets/circular_timer.dart';
import 'widgets/preset_buttons.dart';
import 'widgets/timer_controls.dart';
import 'widgets/session_complete_celebration.dart';
import 'session_history_page.dart';
import 'focus_goal_settings_widget.dart';

/// Focus session page with interactive timer.
class FocusSessionPage extends StatefulWidget {
  const FocusSessionPage({super.key});

  @override
  State<FocusSessionPage> createState() => _FocusSessionPageState();
}

class _FocusSessionPageState extends State<FocusSessionPage>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  // Timer state
  TimerState _timerState = TimerState.idle;
  FocusPreset? _selectedPreset = FocusPreset.pomodoro;
  int _customMinutes = 25;
  int _totalSeconds = 25 * 60;
  int _remainingSeconds = 25 * 60;
  bool _showCelebration = false;

  late Ticker _ticker;
  DateTime? _deadline;
  DateTime? _sessionStartedAt;

  // Custom input
  final TextEditingController _customController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _customController.text = _customMinutes.toString();
    // Don't start ticker yet - start it when timer begins
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _customController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _timerState == TimerState.running &&
        _deadline != null) {
      _updateRemainingTime();
    }
  }

  void _onTick(Duration _) => _updateRemainingTime();

  void _updateRemainingTime() {
    final deadline = _deadline;
    if (_timerState != TimerState.running || deadline == null) return;
    final milliseconds = deadline.difference(DateTime.now()).inMilliseconds;
    final remaining = milliseconds <= 0 ? 0 : (milliseconds / 1000).ceil();
    if (remaining == _remainingSeconds) return;
    setState(() {
      _remainingSeconds = remaining.clamp(0, _totalSeconds);
      if (_remainingSeconds == 0) _onSessionComplete();
    });
  }

  void _onSessionComplete() {
    if (_timerState == TimerState.completed) return;
    _timerState = TimerState.completed;
    _deadline = null;
    _ticker.stop();
    _showCelebration = true;
    unawaited(_saveSession());
  }

  void _onStart() {
    if (_showCelebration || _timerState == TimerState.running) return;
    _sessionStartedAt = DateTime.now();
    _remainingSeconds = _totalSeconds;
    _deadline = DateTime.now().add(Duration(seconds: _remainingSeconds));
    setState(() => _timerState = TimerState.running);
    _ticker.start();
  }

  void _onPause() {
    _updateRemainingTime();
    if (_remainingSeconds == 0) return;
    _deadline = null;
    setState(() {
      _timerState = TimerState.paused;
    });
    _ticker.stop();
  }

  Future<void> _saveSession() async {
    try {
      final tracker = context.read<FocusSessionTracker>();
      final completedAt = DateTime.now();
      final session = FocusSession(
        id: completedAt.microsecondsSinceEpoch.toString(),
        startTime: _sessionStartedAt ??
            completedAt.subtract(Duration(minutes: _customMinutes)),
        completedAt: completedAt,
        durationMinutes: _customMinutes,
        label: _selectedPreset?.label ?? 'Custom $_customMinutes min',
        sessionType: _selectedPreset?.sessionType ?? SessionType.focus,
      );
      await tracker.addSession(session);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save focus session: $error')),
      );
    }
  }

  void _onResume() {
    if (_timerState != TimerState.paused) return;
    _deadline = DateTime.now().add(Duration(seconds: _remainingSeconds));
    setState(() {
      _timerState = TimerState.running;
    });
    _ticker.start();
  }

  void _onCancel() {
    setState(() {
      _timerState = TimerState.idle;
      _remainingSeconds = _totalSeconds;
      _deadline = null;
      _sessionStartedAt = null;
    });
    _ticker.stop();
  }

  void _onPresetSelected(FocusPreset preset) {
    if (_timerState != TimerState.idle) return;
    setState(() {
      _selectedPreset = preset;
      _customMinutes = preset.minutes;
      _totalSeconds = preset.minutes * 60;
      _remainingSeconds = _totalSeconds;
      _customController.text = _customMinutes.toString();
    });
  }

  void _onCustomChanged(int minutes) {
    if (_timerState != TimerState.idle) return;
    setState(() {
      _selectedPreset = null;
      _customMinutes = minutes;
      _totalSeconds = minutes * 60;
      _remainingSeconds = _totalSeconds;
    });
  }

  void _onCelebrationDismiss() {
    setState(() {
      _showCelebration = false;
      _timerState = TimerState.idle;
      _remainingSeconds = _totalSeconds;
      _sessionStartedAt = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: const Text('Focus Session'),
            centerTitle: true,
            elevation: 0,
            backgroundColor: Colors.transparent,
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  CircularTimer(
                    totalSeconds: _totalSeconds,
                    remainingSeconds: _remainingSeconds,
                    size: 240,
                    strokeWidth: 10,
                  ),
                  const SizedBox(height: 32),
                  TimerControls(
                    state: _timerState,
                    onStart: _onStart,
                    onPause: _onPause,
                    onResume: _onResume,
                    onCancel: _onCancel,
                    primaryColor: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 32),
                  PresetButtons(
                    selectedPreset: _selectedPreset,
                    onPresetSelected: _onPresetSelected,
                    customMinutesController: _customController,
                    onCustomChanged: _onCustomChanged,
                  ),
                  const SizedBox(height: 24),
                  _SessionHistoryPreview(),
                  const SizedBox(height: 24),
                  const FocusGoalSettingsWidget(),
                ],
              ),
            ),
          ),
        ),
        if (_showCelebration)
          SessionCompleteCelebration(onDismiss: _onCelebrationDismiss),
      ],
    );
  }
}

class _SessionHistoryPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<FocusSessionTracker>(
      builder: (context, tracker, child) {
        if (!tracker.isInitialized || tracker.sessions.isEmpty) {
          return const SizedBox.shrink();
        }
        final recentSessions = tracker.sessions.take(3).toList();
        final theme = Theme.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Sessions',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SessionHistoryPage(),
                    ),
                  ),
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recentSessions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                return _SessionHistoryTile(session: recentSessions[index]);
              },
            ),
          ],
        );
      },
    );
  }
}

class _SessionHistoryTile extends StatelessWidget {
  // TODO: Testing edit - please work
  const _SessionHistoryTile({required this.session});
  final FocusSession session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.timer_outlined,
              size: 20,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${session.formattedDate} at ${session.formattedTime}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          Text(
            session.durationLabel,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
