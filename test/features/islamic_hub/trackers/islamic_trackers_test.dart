import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/islamic_models.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/charity_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/fasting_tracker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('FastingTracker', () {
    test('surfaces a malformed top-level preference without crashing',
        () async {
      SharedPreferences.setMockInitialValues({StorageKeys.fastingLogs: 42});
      final tracker = FastingTracker();

      await tracker.initialize();

      expect(tracker.isInitialized, isTrue);
      expect(tracker.fastingLogs, isEmpty);
      expect(tracker.loadError, isNotNull);
    });

    test('persists changes, sorts logs, and reports month boundaries',
        () async {
      final tracker = FastingTracker();
      await tracker.initialize();
      final firstDay = DateTime(2026, 3, 1, 23, 59);
      final lastDay = DateTime(2026, 3, 31, 23, 59);
      final nextMonth = DateTime(2026, 4, 1);

      await tracker.addFastingLog(_fastingLog('march-first', firstDay));
      await tracker.addFastingLog(
        _fastingLog('march-last', lastDay, completed: false),
      );
      await tracker.addFastingLog(_fastingLog('april-first', nextMonth));

      expect(
        tracker.getFastsForMonth(DateTime(2026, 3)).map((log) => log.id),
        ['march-last', 'march-first'],
      );
      expect(tracker.getTotalFastsCompleted(), 2);
      expect(
        tracker.getMonthlyBreakdown(DateTime(2026, 3))[FastingType.ashura],
        2,
      );
      expect(
        tracker.getCompletedMonthlyBreakdown(
            DateTime(2026, 3))[FastingType.ashura],
        1,
      );
      expect(
        tracker.getFastsForRange(
          DateTime(2026, 3),
          DateTime(2026, 4),
        ),
        hasLength(2),
      );
      expect(
        tracker.getCompletedFastsForRange(
          DateTime(2026, 3),
          DateTime(2026, 4),
        ),
        hasLength(1),
      );
      expect(
        tracker.getCompletionRateForRange(
          DateTime(2026, 3),
          DateTime(2026, 4),
        ),
        0.5,
      );

      final stored = await SharedPreferences.getInstance();
      final restored = FastingTracker();
      await restored.initialize();
      expect(restored.fastingLogs, hasLength(3));
      expect(stored.containsKey(StorageKeys.fastingLogs), isTrue);
      expect(
        () => restored.fastingLogs.add(_fastingLog('blocked', firstDay)),
        throwsUnsupportedError,
      );
    });

    test('ignores malformed rows and maps new enum values safely', () async {
      SharedPreferences.setMockInitialValues({
        StorageKeys.fastingLogs: jsonEncode([
          {
            'id': 'legacy',
            'date': '2026-03-10T00:00:00.000',
            'type': 'futureType',
            'isCompleted': true,
          },
          {
            'id': 'bad-date',
            'date': 'not-a-date',
            'type': 'ashura',
            'isCompleted': true,
          },
        ]),
      });

      final tracker = FastingTracker();
      await tracker.initialize();

      expect(tracker.fastingLogs, hasLength(1));
      expect(tracker.fastingLogs.single.type, FastingType.other);
    });

    test('rejects duplicate and empty identifiers without changing state',
        () async {
      final tracker = FastingTracker();
      await tracker.initialize();
      final valid = _fastingLog('same-id', DateTime(2026, 3, 1));
      await tracker.addFastingLog(valid);

      await expectLater(
        tracker.addFastingLog(valid),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        tracker.addFastingLog(
          FastingLog(
            id: ' ',
            date: DateTime(2026, 3, 2),
            type: FastingType.other,
            isCompleted: true,
          ),
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(tracker.fastingLogs, [valid]);
    });
  });

  group('CharityTracker', () {
    test('surfaces a malformed top-level preference without crashing',
        () async {
      SharedPreferences.setMockInitialValues({StorageKeys.charityLogs: true});
      final tracker = CharityTracker();

      await tracker.initialize();

      expect(tracker.isInitialized, isTrue);
      expect(tracker.charityLogs, isEmpty);
      expect(tracker.loadError, isNotNull);
    });

    test('keeps totals separate by currency and applies inclusive date ranges',
        () async {
      final tracker = CharityTracker();
      await tracker.initialize();
      await tracker.addCharityLog(
        _charityLog(
          'usd-before',
          DateTime(2026, 2, 28, 23, 59),
          10,
          currency: 'USD',
        ),
      );
      await tracker.addCharityLog(
        _charityLog(
          'usd-in-range',
          DateTime(2026, 3, 1),
          15,
          currency: 'USD',
        ),
      );
      await tracker.addCharityLog(
        _charityLog(
          'eur-in-range',
          DateTime(2026, 3, 31, 23, 59),
          7.5,
          currency: 'EUR',
          jariyah: true,
        ),
      );
      await tracker.addCharityLog(
        _charityLog(
          'eur-after',
          DateTime(2026, 4, 1),
          3,
          currency: 'EUR',
        ),
      );

      expect(tracker.getAmountsByCurrency(), {'USD': 25, 'EUR': 10.5});
      expect(
        tracker.getAmountsByCurrency(
          start: DateTime(2026, 3),
          end: DateTime(2026, 4),
        ),
        {'USD': 15, 'EUR': 7.5},
      );
      expect(tracker.getTotalAmount(currency: 'USD'), 25);
      expect(tracker.getSadaqahJariyahTotal(currency: 'EUR'), 7.5);
      expect(
        tracker.getCharityCountForRange(
          DateTime(2026, 3),
          DateTime(2026, 4),
        ),
        2,
      );
      expect(tracker.getAmountByType(currency: 'EUR'), {'Community': 10.5});
      expect(
        tracker.getAmountsByType(
          currency: 'EUR',
          start: DateTime(2026, 3),
          endExclusive: DateTime(2026, 4),
        ),
        {'Community': 7.5},
      );
      expect(tracker.getUniqueCharityTypes(), ['Community']);
      expect(() => tracker.getTotalAmount(), throwsStateError);
    });

    test('updates and deletes logs while rejecting invalid amounts', () async {
      final tracker = CharityTracker();
      await tracker.initialize();
      final original = _charityLog('one', DateTime(2026, 3, 1), 5);
      await tracker.addCharityLog(original);
      await tracker.updateCharityLog(original.copyWith(amount: 8));
      expect(tracker.getTotalAmount(currency: 'USD'), 8);

      await expectLater(
        tracker.addCharityLog(original.copyWith(id: 'negative', amount: -1)),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        tracker.addCharityLog(
          original.copyWith(id: 'invalid-currency', currency: 'dollars'),
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(tracker.charityLogs, hasLength(1));

      await tracker.deleteCharityLog('one');
      await tracker.deleteCharityLog('missing');
      expect(tracker.charityLogs, isEmpty);
    });

    test('restores numeric amounts and skips corrupt records', () async {
      SharedPreferences.setMockInitialValues({
        StorageKeys.charityLogs: jsonEncode([
          {
            'id': 'legacy',
            'date': '2026-03-10T00:00:00.000',
            'type': 'Food',
            'amount': 12,
            'currency': 'USD',
          },
          {'id': 'bad-amount', 'amount': 'unknown'},
        ]),
      });

      final tracker = CharityTracker();
      await tracker.initialize();

      expect(tracker.charityLogs, hasLength(1));
      expect(tracker.charityLogs.single.amount, 12.0);
      expect(tracker.charityLogs.single.description, isEmpty);
    });
  });
}

FastingLog _fastingLog(
  String id,
  DateTime date, {
  bool completed = true,
}) {
  return FastingLog(
    id: id,
    date: date,
    type: FastingType.ashura,
    isCompleted: completed,
  );
}

CharityLog _charityLog(
  String id,
  DateTime date,
  double amount, {
  String currency = 'USD',
  bool jariyah = false,
}) {
  return CharityLog(
    id: id,
    date: date,
    type: 'Community',
    amount: amount,
    currency: currency,
    description: '',
    isSadaqahJariyah: jariyah,
  );
}
