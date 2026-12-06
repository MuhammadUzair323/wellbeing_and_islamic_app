import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/domain/focus_session.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/trackers/focus_session_tracker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('only completed focus sessions contribute to streaks', () async {
    final tracker = FocusSessionTracker();
    await tracker.initialize();
    final now = DateTime.now();
    final focus = _session('focus', now);
    final breakSession = _session(
      'break',
      now,
      sessionType: SessionType.shortBreak,
    );

    await tracker.addSession(focus);
    expect(tracker.currentStreak, 1);
    await tracker.addSession(breakSession);
    expect(tracker.currentStreak, 1);

    await tracker.updateSession(focus.copyWith(isCompleted: false));
    expect(tracker.currentStreak, 0);

    await tracker.updateSession(
      focus.copyWith(
          isCompleted: true, startTime: now.subtract(const Duration(days: 1))),
    );
    expect(tracker.currentStreak, 0);
    await tracker.deleteSession(focus.id);
    expect(tracker.sessions, hasLength(1));
  });

  test('validates input and persists goal and session updates', () async {
    final tracker = FocusSessionTracker();
    await tracker.initialize();
    await tracker.setDailyGoal(90);

    await expectLater(tracker.setDailyGoal(-1), throwsA(isA<ArgumentError>()));
    await expectLater(
      tracker.addSession(_session('invalid', DateTime.now(), minutes: 0)),
      throwsA(isA<ArgumentError>()),
    );

    await tracker.addSession(_session('valid', DateTime.now()));
    final prefs = await SharedPreferences.getInstance();
    final savedSessions =
        jsonDecode(prefs.getString(StorageKeys.focusSessions)!) as List;
    expect(savedSessions, hasLength(1));
    expect(prefs.getInt(StorageKeys.dailyGoalMinutes), 90);

    await tracker.clearAll();
    expect(tracker.sessions, isEmpty);
    expect(tracker.currentStreak, 0);
  });

  test('keeps valid stored sessions when individual rows are malformed',
      () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      StorageKeys.focusSessions,
      jsonEncode([
        _session('good', DateTime(2026, 6, 10)).toJson(),
        {'id': 'broken', 'startTime': 'not-a-date'},
        _session('also-good', DateTime(2026, 6, 11)).toJson(),
      ]),
    );
    final tracker = FocusSessionTracker();

    await tracker.initialize();

    expect(tracker.sessions.map((session) => session.id).toList(), [
      'also-good',
      'good',
    ]);
  });

  test('goal progress uses completed local-day focus minutes and caps at 100%',
      () async {
    final tracker = FocusSessionTracker();
    await tracker.initialize();
    await tracker.setDailyGoal(30);
    final utcStart = DateTime.now().toUtc();
    await tracker.addSession(_session('today', utcStart, minutes: 45));
    await tracker.addSession(
      _session(
        'abandoned',
        utcStart,
        minutes: 20,
      ).copyWith(isCompleted: false),
    );
    await tracker.addSession(
      _session(
        'break',
        utcStart,
        minutes: 20,
        sessionType: SessionType.shortBreak,
      ),
    );

    expect(tracker.completedFocusMinutesToday, 45);
    expect(tracker.dailyGoalProgress, 1);
  });

  test('date range analytics uses a half-open local interval', () async {
    final tracker = FocusSessionTracker();
    await tracker.initialize();
    final start = DateTime(2026, 6, 10);
    await tracker.addSession(_session('at-start', start));
    await tracker
        .addSession(_session('inside', start.add(const Duration(hours: 4))));
    await tracker
        .addSession(_session('at-end', start.add(const Duration(days: 1))));

    final stats = tracker.getAnalyticsForDateRange(
      start,
      start.add(const Duration(days: 1)),
    );

    expect(stats.completedSessions, 2);
    expect(stats.completedFocusMinutes, 50);
  });
}

FocusSession _session(
  String id,
  DateTime date, {
  int minutes = 25,
  SessionType sessionType = SessionType.focus,
}) {
  return FocusSession(
    id: id,
    startTime: date,
    durationMinutes: minutes,
    label: id,
    sessionType: sessionType,
  );
}
