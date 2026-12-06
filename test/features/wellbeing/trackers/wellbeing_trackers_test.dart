import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/domain/mood_entry.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/domain/routine_habit.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/domain/screen_time_log.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/mood_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/routine_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/screen_time_tracker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('MoodTracker', () {
    test('returns an immutable sorted snapshot and upserts one entry per day',
        () async {
      final tracker = MoodTracker();
      await tracker.initialize();
      final today = DateTime.now();
      final yesterday = today.subtract(const Duration(days: 1));

      await tracker.addEntry(_moodEntry('yesterday', yesterday));
      await tracker.addEntry(_moodEntry('today', today));
      await tracker.addEntry(_moodEntry('today-revised', today, mood: 5));

      expect(tracker.entries.map((entry) => entry.id),
          ['today-revised', 'yesterday']);
      expect(tracker.getTodaysEntry()?.mood, 5);
      expect(tracker.getCurrentStreak(), 2);
      expect(
        () => tracker.entries.add(_moodEntry('invalid', today)),
        throwsUnsupportedError,
      );
    });

    test('rejects out-of-range ratings without persisting an entry', () async {
      final tracker = MoodTracker();
      await tracker.initialize();

      await expectLater(
        tracker.addEntry(_moodEntry('invalid', DateTime.now(), mood: 6)),
        throwsA(isA<ArgumentError>()),
      );
      expect(tracker.entries, isEmpty);
    });

    test('filters history inclusively and calculates date-range averages',
        () async {
      final tracker = MoodTracker();
      await tracker.initialize();
      final today = DateTime.now();
      final older = today.subtract(const Duration(days: 40));
      await tracker.addEntry(_moodEntry('older', older, mood: 1));
      await tracker.addEntry(_moodEntry('today', today, mood: 5));

      expect(
        tracker
            .getEntriesBetween(
              DateTime(today.year, today.month, today.day - 6),
              today,
            )
            .map((entry) => entry.id),
        ['today'],
      );
      expect(
        tracker.getAverageBetween(today, today),
        (mood: 5.0, energy: 3.0),
      );
      expect(tracker.getEntriesBetween(today, older), isEmpty);
    });

    test('serializes journal dates as stable calendar days and edits upsert',
        () async {
      final tracker = MoodTracker();
      await tracker.initialize();
      final lateNight = DateTime(2026, 3, 5, 23, 58);
      final first = _moodEntry('first', lateNight);
      expect(first.toJson()['date'], '2026-03-05');
      expect(MoodEntry.fromJson(first.toJson()).date, DateTime(2026, 3, 5));

      await tracker.addEntry(first);
      await tracker.addEntry(_moodEntry('second', DateTime(2026, 3, 4)));
      await tracker.updateEntry(_moodEntry('second', lateNight, mood: 4));
      expect(tracker.entries, hasLength(1));
      expect(tracker.entries.single.id, 'second');
    });

    test('skips malformed stored journal rows without losing valid entries',
        () async {
      final valid = _moodEntry('valid', DateTime(2026, 4, 9)).toJson();
      SharedPreferences.setMockInitialValues({
        StorageKeys.moodEntries: '[${jsonEncode(valid)},{"id":"broken"}]',
      });
      final tracker = MoodTracker();
      await tracker.initialize();

      expect(tracker.entries.map((entry) => entry.id), ['valid']);
      expect(tracker.initializationError, isNull);
    });
  });

  group('RoutineTracker', () {
    test('loads starter routines and records daily progress by habit',
        () async {
      final tracker = RoutineTracker();
      await tracker.initialize();

      expect(tracker.routines, hasLength(2));
      final habit = tracker.routines.first.habits.first;
      final now = DateTime.now();
      await tracker.logHabit(
        HabitLog(
          id: 'today-${habit.id}',
          habitId: habit.id,
          date: now,
          count: 1,
        ),
      );
      expect(tracker.getTodaysProgress()[habit.id], 1);
      expect(tracker.getTodaysCompletedCount(), 1);
      expect(
        () => tracker.logs.add(
          HabitLog(
            id: 'blocked',
            habitId: habit.id,
            date: now,
            count: 1,
          ),
        ),
        throwsUnsupportedError,
      );
    });

    test('rejects invalid counts and duplicate routine IDs', () async {
      final tracker = RoutineTracker();
      await tracker.initialize();
      final duplicate = tracker.routines.first;

      await expectLater(
        tracker.addRoutine(duplicate),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        tracker.logHabit(
          HabitLog(
            id: 'negative',
            habitId: 'habit',
            date: DateTime.now(),
            count: -1,
          ),
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(tracker.routines, hasLength(2));
    });

    test('uses supported icon constants when restoring persisted custom icons',
        () {
      final habit = Habit.fromJson({
        'id': 'custom',
        'title': 'Custom',
        'icon': 0x7fffffff,
        'color': 0xff123456,
      });

      expect(habit.icon, Icons.check_circle_outline);
      expect(habit.color.toARGB32(), 0xff123456);
    });

    test('plans weekdays and counts completion only when the target is met',
        () async {
      final tracker = RoutineTracker();
      await tracker.initialize();
      final today = DateTime.now();
      final habit = Habit(
        id: 'targeted-habit',
        title: 'Read',
        icon: Icons.menu_book_outlined,
        color: Colors.blue,
        targetCount: 2,
        weekdays: [today.weekday],
      );
      await tracker.addRoutine(
        Routine(id: 'targeted-routine', name: 'Reading', habits: [habit]),
      );
      final plannedCount = tracker.getScheduledHabitCountForDate(today);
      expect(tracker.isHabitScheduledOn(habit.id, today), isTrue);
      expect(
        tracker.isHabitScheduledOn(
          habit.id,
          DateTime(today.year, today.month, today.day + 1),
        ),
        isFalse,
      );
      expect(plannedCount, 13);

      await tracker.logHabit(
        HabitLog(
          id: 'read-today',
          habitId: habit.id,
          date: today,
          count: 1,
        ),
      );
      expect(tracker.getCompletedCountForDate(today), 0);
      await tracker.logHabit(
        HabitLog(
          id: 'read-today',
          habitId: habit.id,
          date: today,
          count: 2,
        ),
      );
      expect(tracker.getCompletedCountForDate(today), 1);
      expect(tracker.getHabitStreak(habit.id), 1);
      expect(
          HabitLog.fromJson(tracker.getLogForDate(habit.id, today)!.toJson())
              .date,
          DateTime(today.year, today.month, today.day));
    });

    test('rejects empty or repeated weekday plans and cross-routine habit IDs',
        () async {
      final tracker = RoutineTracker();
      await tracker.initialize();
      final badRoutine = Routine(
        id: 'bad-days',
        name: 'Bad days',
        habits: [
          const Habit(
            id: 'empty-week',
            title: 'Walk',
            icon: Icons.directions_walk,
            color: Colors.green,
            weekdays: [],
          ),
        ],
      );
      await expectLater(
        tracker.addRoutine(badRoutine),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        tracker.addRoutine(
          Routine(
            id: 'duplicate-habit',
            name: 'Duplicate',
            habits: [tracker.routines.first.habits.first],
          ),
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('keeps an intentionally empty routine list after reload', () async {
      final tracker = RoutineTracker();
      await tracker.initialize();
      for (final routine in tracker.routines) {
        await tracker.deleteRoutine(routine.id);
      }

      final restoredTracker = RoutineTracker();
      await restoredTracker.initialize();
      expect(restoredTracker.routines, isEmpty);
    });
  });

  group('ScreenTimeTracker', () {
    test(
        'keeps one check-in per date and calculates completed wind-down streak',
        () async {
      final tracker = ScreenTimeTracker();
      await tracker.initialize();
      final today = DateTime.now();
      final yesterday = today.subtract(const Duration(days: 1));

      await tracker.addLog(_screenLog('yesterday', yesterday));
      await tracker.addLog(_screenLog('today', today));
      await tracker.addLog(
        _screenLog('today-revised', today, phoneFreeMinutes: 240),
      );

      expect(tracker.logs, hasLength(2));
      expect(tracker.getTodaysLog()?.phoneFreeMinutes, 240);
      expect(tracker.getCurrentStreak(), 2);
      expect(
        () => tracker.logs.add(_screenLog('blocked', today)),
        throwsUnsupportedError,
      );
    });

    test('rejects invalid minutes and detox ratings', () async {
      final tracker = ScreenTimeTracker();
      await tracker.initialize();

      await expectLater(
        tracker.addLog(
          _screenLog('too-long', DateTime.now(), phoneFreeMinutes: 1441),
        ),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        tracker.addLog(
          _screenLog('invalid-rating', DateTime.now(), detoxLevel: 0),
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(tracker.logs, isEmpty);
    });

    test('tracks screen-break goals, wind-down steps and date-filtered logs',
        () async {
      final tracker = ScreenTimeTracker();
      await tracker.initialize();
      await tracker.setDailyBreakGoal(6);
      final today = DateTime.now();
      final old = today.subtract(const Duration(days: 40));
      await tracker.addLog(
        _screenLog(
          'older',
          old,
          screenBreaksCompleted: 2,
        ),
      );
      final todayLog = _screenLog(
        'today',
        today,
        screenBreaksCompleted: 5,
      );
      await tracker.addLog(todayLog);
      expect(tracker.getLogForDate(today)?.screenBreaksCompleted, 5);
      expect(tracker.getWeeklyScreenBreaks().values.first, 5);
      expect(
        tracker
            .getLogsBetween(
              DateTime(today.year, today.month, today.day - 6),
              today,
            )
            .map((log) => log.id),
        ['today'],
      );
      expect(
        todayLog.toJson()['date'],
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}',
      );

      final restoredTracker = ScreenTimeTracker();
      await restoredTracker.initialize();
      expect(restoredTracker.dailyBreakGoal, 6);
      expect(restoredTracker.getTodaysLog()?.screenBreaksCompleted, 5);
    });

    test('migrates completed legacy wind-downs to the checklist history',
        () async {
      final date = DateTime(2026, 2, 1);
      SharedPreferences.setMockInitialValues({
        StorageKeys.screenTimeLogs: jsonEncode([
          {
            'id': 'legacy',
            'date': date.toIso8601String(),
            'phoneFreeMinutes': 60,
            'windDownCompleted': true,
            'dopamineDetoxLevel': 4,
          },
        ]),
      });
      final tracker = ScreenTimeTracker();
      await tracker.initialize();

      expect(
        tracker.logs.single.completedWindDownItems,
        WindDownItem.values.map((item) => item.name),
      );
      expect(tracker.logs.single.windDownCompleted, isTrue);
    });

    test('rejects invalid break counts and wind-down checklist values',
        () async {
      final tracker = ScreenTimeTracker();
      await tracker.initialize();
      await expectLater(
        tracker.addLog(
          _screenLog('too-many-breaks', DateTime.now(),
              screenBreaksCompleted: 25),
        ),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        tracker.addLog(
          ScreenTimeLog(
            id: 'unknown-wind-down',
            date: DateTime.now(),
            phoneFreeMinutes: 0,
            windDownCompleted: false,
            dopamineDetoxLevel: 3,
            completedWindDownItems: const ['not-a-wind-down-item'],
          ),
        ),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
          tracker.setDailyBreakGoal(0), throwsA(isA<ArgumentError>()));
    });
  });
}

MoodEntry _moodEntry(
  String id,
  DateTime date, {
  int mood = 3,
}) {
  return MoodEntry(
    id: id,
    date: date,
    mood: mood,
    energy: 3,
    gratitudeList: const [],
  );
}

ScreenTimeLog _screenLog(
  String id,
  DateTime date, {
  int phoneFreeMinutes = 90,
  int detoxLevel = 3,
  int screenBreaksCompleted = 0,
  bool windDownCompleted = true,
  List<String>? completedWindDownItems,
}) {
  return ScreenTimeLog(
    id: id,
    date: date,
    phoneFreeMinutes: phoneFreeMinutes,
    windDownCompleted: windDownCompleted,
    dopamineDetoxLevel: detoxLevel,
    screenBreaksCompleted: screenBreaksCompleted,
    completedWindDownItems: completedWindDownItems ??
        (windDownCompleted
            ? WindDownItem.values.map((item) => item.name).toList()
            : const []),
  );
}
