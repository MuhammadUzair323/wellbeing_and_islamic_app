import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/quran_log.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/quran_reading_plan.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/quran_tracker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('supports date totals, editing, deletion, and daily targets', () async {
    final tracker = QuranTracker();
    await tracker.initialize();
    final today = DateTime.now();
    final first = QuranLog(
      date: today,
      pagesRead: 4,
      note: 'Al-Baqarah',
    );
    await tracker.addLog(first);
    final log = tracker.logs.single;
    await tracker.addLog(QuranLog(date: today, pagesRead: 3));

    expect(tracker.getPagesReadForDate(today), 7);
    expect(tracker.pagesReadToday, 7);
    expect(tracker.getLogsForDate(today), hasLength(2));
    expect(tracker.currentStreak, 1);
    expect(() => tracker.logs.clear(), throwsUnsupportedError);

    await tracker.updateLog(log.copyWith(pagesRead: 2));
    expect(tracker.getPagesReadForDate(today), 5);
    await tracker.setDailyTarget(10);
    expect(tracker.dailyTargetPages, 10);
    await expectLater(tracker.setDailyTarget(605), throwsArgumentError);

    await tracker.deleteLog(log.id);
    expect(tracker.getPagesReadForDate(today), 3);
    await tracker.deleteLog(tracker.logs.single.id);
    expect(tracker.currentStreak, 0);

    final prefs = await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString(StorageKeys.quranLogs)!), isEmpty);
  });

  test('migrates historic logs without IDs and rejects invalid page totals',
      () async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.quranLogs: jsonEncode([
        {
          'date': '2026-03-10T00:00:00.000',
          'pagesRead': 2,
          'note': 'legacy',
        },
      ]),
    });

    final tracker = QuranTracker();
    await tracker.initialize();
    expect(tracker.logs.single.id, startsWith('legacy_'));

    await expectLater(
      tracker.addLog(QuranLog(date: DateTime.now(), pagesRead: 0)),
      throwsArgumentError,
    );
  });

  test('tracks study markers, reflections, date ranges, and reading progress',
      () async {
    final tracker = QuranTracker();
    await tracker.initialize();
    final first = DateTime(2026, 12, 1, 8);
    final second = DateTime(2026, 12, 2, 20);
    await tracker.addLog(
      QuranLog(
        date: first,
        pagesRead: 5,
        surahName: 'Al-Baqarah',
        juzNumber: 1,
        lastPageRead: 12,
        reflection: 'Read with patience.',
      ),
    );
    await tracker.addLog(
      QuranLog(
        date: second,
        pagesRead: 3,
        lastPageRead: 15,
        reflection: 'Notice the repeated reminder.',
      ),
    );
    await tracker.addLog(
      QuranLog(date: DateTime(2026, 12, 3), pagesRead: 4),
    );

    expect(
      tracker.getPagesReadBetween(DateTime(2026, 12, 2), DateTime(2026, 12, 3)),
      3,
    );
    expect(tracker.totalPagesLogged, 12);
    expect(tracker.reflectionsCount, 2);
    expect(tracker.highestPageRead, 15);
    expect(
      tracker
          .getReflections(
            start: DateTime(2026, 12, 2),
            endExclusive: DateTime(2026, 12, 3),
          )
          .single
          .reflection,
      'Notice the repeated reminder.',
    );

    final restored = QuranTracker();
    await restored.initialize();
    expect(restored.logs.first.surahName, isNull);
    expect(restored.logs.first.reflection, isNull);
    expect(restored.highestPageRead, 15);
    expect(restored.reflectionsCount, 2);
  });

  test('skips malformed rows while retaining valid Quran study entries',
      () async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.quranLogs: jsonEncode([
        {
          'id': 'valid',
          'date': '2026-03-10T00:00:00.000',
          'pagesRead': 2,
          'surahName': 'An-Nas',
          'juzNumber': 30,
          'lastPageRead': 604,
          'reflection': 'A reflection',
        },
        {
          'id': 'invalid-page-marker',
          'date': '2026-03-11T00:00:00.000',
          'pagesRead': 1,
          'lastPageRead': 605,
        },
        {'id': 'bad-date', 'date': 'not-a-date', 'pagesRead': 3},
      ]),
    });

    final tracker = QuranTracker();
    await tracker.initialize();

    expect(tracker.logs, hasLength(1));
    expect(tracker.logs.single.id, 'valid');
    expect(tracker.highestPageRead, 604);
  });

  test('rejects invalid study coordinates and date ranges', () async {
    final tracker = QuranTracker();
    await tracker.initialize();

    await expectLater(
      tracker.addLog(
        QuranLog(date: DateTime.now(), pagesRead: 1, juzNumber: 31),
      ),
      throwsArgumentError,
    );
    await expectLater(
      tracker.addLog(
        QuranLog(date: DateTime.now(), pagesRead: 1, lastPageRead: 0),
      ),
      throwsArgumentError,
    );
    expect(
      () => tracker.getPagesReadBetween(DateTime(2026, 2), DateTime(2026, 1)),
      throwsArgumentError,
    );
  });

  test('surfaces malformed history while remaining usable', () async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.quranLogs: 'not-json',
    });

    final tracker = QuranTracker();
    await tracker.initialize();

    expect(tracker.isInitialized, isTrue);
    expect(tracker.logs, isEmpty);
    expect(tracker.loadError, isNotNull);
    await tracker.addLog(QuranLog(date: DateTime.now(), pagesRead: 1));
    expect(tracker.logs, hasLength(1));
  });

  test('persists plans through pause, resume, progress, and completion',
      () async {
    final tracker = QuranTracker();
    await tracker.initialize();
    final plan = QuranReadingPlan(
      id: 'test-plan',
      title: 'Three page plan',
      startPage: 1,
      endPage: 3,
      startedAt: DateTime(2026, 3, 1),
      targetDays: 2,
    );

    await tracker.addReadingPlan(plan);
    expect(tracker.activeReadingPlans.single.id, plan.id);
    await expectLater(tracker.addReadingPlan(plan), throwsArgumentError);

    await tracker.setReadingPlanPaused(plan.id, paused: true);
    expect(tracker.readingPlans.single.status, QuranReadingPlanStatus.paused);
    await expectLater(
      tracker.recordReadingPlanProgress(plan.id, 1),
      throwsStateError,
    );
    expect(tracker.readingPlans.single.currentPage, 0);
    await tracker.setReadingPlanPaused(plan.id, paused: false);
    await tracker.recordReadingPlanProgress(plan.id, 2);
    expect(tracker.readingPlans.single.pagesCompleted, 2);
    await tracker.recordReadingPlanProgress(plan.id, 3);
    expect(
      tracker.readingPlans.single.status,
      QuranReadingPlanStatus.completed,
    );
    expect(tracker.activeReadingPlans, isEmpty);

    final stored = await SharedPreferences.getInstance();
    expect(
      jsonDecode(stored.getString(StorageKeys.quranReadingPlans)!),
      hasLength(1),
    );
    final restored = QuranTracker();
    await restored.initialize();
    expect(restored.readingPlans.single.currentPage, 3);
    expect(
      restored.readingPlans.single.status,
      QuranReadingPlanStatus.completed,
    );
    await restored.deleteReadingPlan(plan.id);
    expect(restored.readingPlans, isEmpty);
  });

  test('skips malformed reading plans and reports the affected data', () async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.quranReadingPlans: jsonEncode([
        {
          'id': 'valid',
          'title': 'Valid plan',
          'startPage': 1,
          'endPage': 5,
          'currentPage': 0,
          'startedAt': '2026-03-01T00:00:00.000',
          'targetDays': 5,
          'status': 'active',
          'lastProgressAt': null,
        },
        {'id': 'invalid', 'title': 'Bad row'},
      ]),
    });

    final tracker = QuranTracker();
    await tracker.initialize();

    expect(tracker.readingPlans, hasLength(1));
    expect(tracker.readingPlans.single.id, 'valid');
    expect(tracker.loadError, contains('1 invalid Quran plan was skipped'));
  });
}
