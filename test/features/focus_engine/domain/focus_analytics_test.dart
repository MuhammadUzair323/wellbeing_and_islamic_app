import 'package:flutter_test/flutter_test.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/domain/focus_analytics.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/domain/focus_session.dart';

void main() {
  test('weekly buckets include both local calendar boundaries exactly once',
      () {
    final now = DateTime(2026, 6, 15, 12);
    final firstOfWeek = DateTime(2026, 6, 9, 0);
    final lastDay = DateTime(2026, 6, 15, 23, 59);
    final nextDay = DateTime(2026, 6, 16, 0);
    final sessions = [
      _session('first', firstOfWeek),
      _session('last', lastDay),
      _session('outside', nextDay),
    ];

    final buckets = FocusAnalytics.weeklyTrend(sessions, now: now);

    expect(buckets, hasLength(7));
    expect(buckets.first.start, DateTime(2026, 6, 9));
    expect(buckets.last.endExclusive, DateTime(2026, 6, 16));
    expect(buckets.first.stats.completedSessions, 1);
    expect(buckets.last.stats.completedSessions, 1);
    expect(
      buckets.fold<int>(
        0,
        (sum, bucket) => sum + bucket.stats.completedSessions,
      ),
      2,
    );
  });

  test('UTC timestamps are bucketed by their local calendar date', () {
    final now = DateTime(2026, 6, 15, 12);
    final utcSession = _session('utc', DateTime.utc(2026, 6, 10, 0, 30));
    final buckets = FocusAnalytics.weeklyTrend([utcSession], now: now);
    final localStart = utcSession.startTime.toLocal();
    final matchingBucket = buckets.singleWhere(
      (bucket) => bucket.contains(utcSession.startTime),
    );

    expect(matchingBucket.start,
        DateTime(localStart.year, localStart.month, localStart.day));
    expect(matchingBucket.stats.completedFocusMinutes, 25);
    expect(
      buckets.fold<int>(
        0,
        (sum, bucket) => sum + bucket.stats.completedSessions,
      ),
      1,
    );
  });

  test('monthly trend crosses year boundaries and counts only focus sessions',
      () {
    final sessions = [
      _session('december', DateTime(2025, 12, 31, 23)),
      _session('january', DateTime(2026, 1, 1)),
      _session('break', DateTime(2026, 1, 2), type: SessionType.shortBreak),
    ];

    final buckets = FocusAnalytics.monthlyTrend(
      sessions,
      now: DateTime(2026, 1, 20),
      monthCount: 2,
    );

    expect(buckets.map((bucket) => bucket.start).toList(), [
      DateTime(2025, 12),
      DateTime(2026, 1),
    ]);
    expect(buckets.first.stats.completedFocusMinutes, 25);
    expect(buckets.last.stats.completedSessions, 1);
  });

  test(
      'summary reports completions, abandonments, interruptions and empty state',
      () {
    final summary = FocusAnalytics.summary([
      _session('done', DateTime(2026), minutes: 40, interruptions: 2),
      _session(
        'abandoned',
        DateTime(2026, 1, 2),
        completed: false,
        interruptions: 1,
      ),
      _session('break', DateTime(2026, 1, 3), type: SessionType.shortBreak),
    ]);
    final empty = FocusAnalytics.summary(const []);

    expect(summary.completedSessions, 1);
    expect(summary.abandonedSessions, 1);
    expect(summary.completedFocusMinutes, 40);
    expect(summary.interruptions, 3);
    expect(summary.completionRate, 0.5);
    expect(empty.totalSessions, 0);
    expect(empty.completionRate, 0);
    expect(empty.averageFocusMinutes, 0);
    expect(FocusAnalytics.weeklyTrend(const [], now: DateTime(2026)),
        hasLength(7));
  });
}

FocusSession _session(
  String id,
  DateTime start, {
  int minutes = 25,
  bool completed = true,
  int interruptions = 0,
  SessionType type = SessionType.focus,
}) {
  return FocusSession(
    id: id,
    startTime: start,
    durationMinutes: minutes,
    label: id,
    isCompleted: completed,
    interruptionCount: interruptions,
    sessionType: type,
  );
}
