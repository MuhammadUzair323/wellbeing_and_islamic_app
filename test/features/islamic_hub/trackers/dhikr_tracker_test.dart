import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/dhikr.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/dhikr_tracker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('provides default counters and tracks daily recitations across reset',
      () async {
    final tracker = DhikrTracker();
    await tracker.initialize();

    expect(tracker.sessions, hasLength(4));
    await tracker.increment('subhanallah');
    await tracker.increment('subhanallah');
    final today = DateTime.now();
    expect(tracker.getCountForDate(today), 2);

    await tracker.reset('subhanallah');
    expect(
      tracker.sessions
          .singleWhere((session) => session.id == 'subhanallah')
          .count,
      0,
    );
    expect(tracker.getCountForDate(today), 2);

    final restored = DhikrTracker();
    await restored.initialize();
    expect(restored.getCountForDate(today), 2);
  });

  test('migrates legacy counter data and validates new goals', () async {
    final updatedAt = DateTime.now();
    SharedPreferences.setMockInitialValues({
      StorageKeys.dhikrSessions: jsonEncode({
        'legacy': {
          'id': 'legacy',
          'name': 'Legacy',
          'count': 5,
          'goal': 10,
          'updatedAt': updatedAt.toIso8601String(),
        },
      }),
    });

    final tracker = DhikrTracker();
    await tracker.initialize();

    expect(tracker.getCountForDate(updatedAt), 5);
    await expectLater(tracker.setGoal('legacy', 0), throwsArgumentError);
    await tracker.setGoal('legacy', 25);
    expect(
      tracker.sessions.singleWhere((session) => session.id == 'legacy').goal,
      25,
    );
  });

  test('rejects duplicate IDs and supports deleting a custom counter',
      () async {
    final tracker = DhikrTracker();
    await tracker.initialize();
    final custom = DhikrSession(
      id: 'custom',
      name: 'Custom',
      count: 0,
      goal: 7,
      updatedAt: DateTime.now(),
    );
    await tracker.addSession(custom);
    await expectLater(tracker.addSession(custom), throwsArgumentError);
    await tracker.deleteSession(custom.id);
    expect(tracker.sessions.any((session) => session.id == custom.id), isFalse);
  });

  test('summarizes per-day totals and goals from the persisted history',
      () async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.dhikrSessions: jsonEncode({
        'morning': {
          'id': 'morning',
          'name': 'Morning',
          'count': 9,
          'goal': 5,
          'updatedAt': '2026-12-02T08:00:00.000',
          'dailyCounts': {'2026-12-01': 5, '2026-12-02': 4},
        },
        'evening': {
          'id': 'evening',
          'name': 'Evening',
          'count': 3,
          'goal': 3,
          'updatedAt': '2026-12-02T09:00:00.000',
          'dailyCounts': {'2026-12-01': 2, '2026-12-02': 3},
        },
      }),
    });

    final tracker = DhikrTracker();
    await tracker.initialize();

    expect(tracker.getCountForDate(DateTime(2026, 12, 1)), 7);
    expect(tracker.getCountForDate(DateTime(2026, 12, 2)), 7);
    expect(tracker.getGoalsMetForDate(DateTime(2026, 12, 1)), 1);
    expect(tracker.getGoalsMetForDate(DateTime(2026, 12, 2)), 1);
    expect(
      tracker.getRecentDailyCounts(
        days: 2,
        throughDate: DateTime(2026, 12, 2),
      ),
      {
        DateTime(2026, 12, 1): 7,
        DateTime(2026, 12, 2): 7,
      },
    );
    expect(() => tracker.getRecentDailyCounts(days: 0), throwsArgumentError);
  });

  test('keeps valid counters when one stored counter is malformed', () async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.dhikrSessions: jsonEncode({
        'valid': {
          'id': 'valid',
          'name': 'Valid',
          'count': 1,
          'goal': 3,
          'updatedAt': '2026-12-02T09:00:00.000',
        },
        'broken': {'id': 'broken'},
      }),
    });

    final tracker = DhikrTracker();
    await tracker.initialize();
    expect(tracker.sessions.map((session) => session.id), ['valid']);
  });
}
