import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/prayer.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/prayer_tracker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('tracks the five obligatory prayers and restores the selected day',
      () async {
    final today = DateTime.now();
    final tracker = PrayerTracker();
    await tracker.loadForDate(today);

    expect(tracker.activeDate, DateTime(today.year, today.month, today.day));
    expect(tracker.completedOnActiveDate, 0);
    expect(tracker.totalPrayers, 5);
    expect(tracker.allCompletedOnActiveDate, isFalse);

    for (final prayer in Prayer.values.where((value) => value.isObligatory)) {
      await tracker.togglePrayer(prayer);
    }
    expect(tracker.allCompletedOnActiveDate, isTrue);
    expect(tracker.completedOnActiveDate, 5);

    final restored = PrayerTracker();
    await restored.loadForDate(today);
    expect(restored.activeDatePrayers, tracker.activeDatePrayers);
    expect(restored.streak, 1);
    await restored.togglePrayer(Prayer.fajr);
    expect(restored.allCompletedOnActiveDate, isFalse);
    expect(restored.streak, 0);
  });

  test('maintains separate prayer state for different dates', () async {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    final tracker = PrayerTracker();
    await tracker.loadForDate(yesterday);
    await tracker.togglePrayer(Prayer.fajr);
    await tracker.loadForDate(today);

    expect(tracker.activeDatePrayers[Prayer.fajr], isFalse);
    expect(tracker.activeDatePrayers[Prayer.isha], isFalse);
  });

  test('summarizes historical obligatory prayer markers without changing date',
      () async {
    final first = DateTime(2026, 12, 1);
    final second = DateTime(2026, 12, 2);
    final tracker = PrayerTracker();
    await tracker.loadForDate(second);
    await tracker.togglePrayer(Prayer.fajr);
    await tracker.loadForDate(first);
    await tracker.togglePrayer(Prayer.fajr);
    await tracker.togglePrayer(Prayer.dhuhr);

    final selectedDateBefore = tracker.activeDate;
    final analytics = await tracker.getObligatoryCompletionsByDate(
      start: first,
      end: second,
    );

    expect(analytics, {first: 2, second: 1});
    expect(tracker.activeDate, selectedDateBefore);
    expect(tracker.activeDatePrayers[Prayer.fajr], isTrue);
  });

  test('validates bounded history query dates', () async {
    final tracker = PrayerTracker();
    await expectLater(
      tracker.getObligatoryCompletionsByDate(
        start: DateTime(2026, 2),
        end: DateTime(2026, 1),
      ),
      throwsArgumentError,
    );
    await expectLater(
      tracker.getObligatoryCompletionsByDate(
        start: DateTime(2020),
        end: DateTime(2022),
      ),
      throwsArgumentError,
    );
  });
}
