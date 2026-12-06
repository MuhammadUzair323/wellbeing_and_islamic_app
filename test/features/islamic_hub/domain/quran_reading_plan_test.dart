import 'package:flutter_test/flutter_test.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/quran_reading_plan.dart';

void main() {
  final start = DateTime(2026, 3, 1, 15);

  test('round-trips plan configuration, status, and progress timestamp', () {
    final plan = QuranReadingPlan(
      id: 'ramadan-reading',
      title: 'Read the Quran over ten days',
      startPage: 21,
      endPage: 50,
      currentPage: 29,
      startedAt: start,
      targetDays: 10,
      lastProgressAt: DateTime(2026, 3, 3, 18, 30),
    );

    final restored = QuranReadingPlan.fromJson(plan.toJson());

    expect(restored.id, plan.id);
    expect(restored.title, plan.title);
    expect(restored.startPage, 21);
    expect(restored.endPage, 50);
    expect(restored.currentPage, 29);
    expect(restored.startedAt, DateTime(2026, 3, 1));
    expect(restored.lastProgressAt, plan.lastProgressAt);
    expect(restored.progress, 0.3);
  });

  test('calculates schedule pace, due pages, and overdue catch-up', () {
    final plan = QuranReadingPlan(
      id: 'daily-reading',
      title: 'Thirty page reading plan',
      startPage: 1,
      endPage: 30,
      startedAt: DateTime(2026, 3, 1),
      targetDays: 10,
    );

    expect(plan.plannedPagesPerDay, 3);
    expect(plan.pagesDueBy(DateTime(2026, 3, 3)), 9);
    expect(plan.daysRemaining(asOf: DateTime(2026, 3, 3)), 7);
    expect(plan.recommendedPagesPerDay(asOf: DateTime(2026, 3, 3)), 5);
    expect(plan.pagesDueBy(DateTime(2026, 2, 28)), 0);

    final behindSchedule = plan.recordThroughPage(5);
    expect(behindSchedule.pagesDueBy(DateTime(2026, 3, 3)), 4);
    expect(
        behindSchedule.recommendedPagesPerDay(
          asOf: DateTime(2026, 3, 15),
        ),
        25);
  });

  test('advances monotonically and completes only at the final page', () {
    final plan = QuranReadingPlan(
      id: 'short-plan',
      title: 'Short reading plan',
      startPage: 10,
      endPage: 12,
      startedAt: start,
      targetDays: 3,
    );

    final partial = plan.recordThroughPage(11, recordedAt: start);
    expect(partial.pagesCompleted, 2);
    expect(partial.pagesRemaining, 1);
    expect(partial.status, QuranReadingPlanStatus.active);
    expect(partial.lastProgressAt, start);
    expect(() => partial.recordThroughPage(11), throwsArgumentError);
    expect(() => partial.recordThroughPage(13), throwsArgumentError);

    final complete = partial.recordThroughPage(12);
    expect(complete.isCompleted, isTrue);
    expect(complete.progress, 1);
    expect(() => complete.recordThroughPage(13), throwsStateError);
  });

  test('pauses and resumes without losing reading progress', () {
    final plan = QuranReadingPlan(
      id: 'paused-plan',
      title: 'Paused reading plan',
      startPage: 1,
      endPage: 20,
      currentPage: 5,
      startedAt: start,
      targetDays: 5,
    );

    final paused = plan.pause();
    expect(paused.status, QuranReadingPlanStatus.paused);
    expect(paused.pagesDueBy(DateTime(2026, 3, 2)), 0);
    expect(paused.currentPage, 5);
    expect(paused.resume().status, QuranReadingPlanStatus.active);
    expect(identical(paused.pause(), paused), isTrue);
  });

  test('rejects invalid page ranges, durations, and completed states', () {
    expect(
      () => QuranReadingPlan(
        id: 'bad-range',
        title: 'Invalid range',
        startPage: 604,
        endPage: 605,
        startedAt: start,
        targetDays: 5,
      ),
      throwsArgumentError,
    );
    expect(
      () => QuranReadingPlan(
        id: 'bad-days',
        title: 'Invalid duration',
        startPage: 1,
        endPage: 5,
        startedAt: start,
        targetDays: 0,
      ),
      throwsArgumentError,
    );
    expect(
      () => QuranReadingPlan(
        id: 'false-complete',
        title: 'Not complete',
        startPage: 1,
        endPage: 5,
        currentPage: 2,
        startedAt: start,
        targetDays: 3,
        status: QuranReadingPlanStatus.completed,
      ),
      throwsArgumentError,
    );
    expect(
      () => QuranReadingPlan.fromJson({
        ...QuranReadingPlan(
          id: 'valid',
          title: 'Valid plan',
          startPage: 1,
          endPage: 5,
          startedAt: start,
          targetDays: 3,
        ).toJson(),
        'status': 'unknown',
      }),
      throwsFormatException,
    );
  });
}
