import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/dua.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/dua_tracker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('persists custom dua create, edit, favorite and delete flows', () async {
    final tracker = DuaTracker();
    await tracker.initialize();
    final dua = _dua('personal-1', 'For patience');

    await tracker.addCustomDua(dua);
    await tracker.toggleFavorite(dua.id);
    await tracker.updateCustomDua(dua.copyWith());

    final restored = DuaTracker();
    await restored.initialize();
    expect(restored.customDuas, [dua]);
    expect(restored.isFavorite(dua.id), isTrue);

    await restored.deleteCustomDua(dua.id);
    expect(restored.customDuas, isEmpty);
    expect(restored.isFavorite(dua.id), isFalse);

    final prefs = await SharedPreferences.getInstance();
    expect(
      jsonDecode(prefs.getString(StorageKeys.customDuas)!),
      isEmpty,
    );
    expect(prefs.getStringList(StorageKeys.favoriteDuas), isEmpty);
  });

  test('rejects duplicate IDs and invalid personal dua fields', () async {
    final tracker = DuaTracker();
    await tracker.initialize();
    final dua = _dua('duplicate', 'A dua');
    await tracker.addCustomDua(dua);

    await expectLater(tracker.addCustomDua(dua), throwsArgumentError);
    await expectLater(
      tracker.addCustomDua(_dua('missing-arabic', 'Missing Arabic').copyWith(
        arabicText: '',
      )),
      throwsArgumentError,
    );
    expect(tracker.customDuas, [dua]);
  });

  test('skips corrupt custom records and sanitizes favorites', () async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.favoriteDuas: [' valid ', '', 3],
      StorageKeys.customDuas: jsonEncode([
        _dua('valid', 'Valid').toJson(),
        {'id': 'broken'},
      ]),
    });

    final tracker = DuaTracker();
    await tracker.initialize();

    expect(tracker.customDuas.map((dua) => dua.id), ['valid']);
    expect(tracker.favoriteIds, ['valid']);
    expect(tracker.isFavorite('valid'), isTrue);
  });

  test('reports unreadable custom collection storage without blocking library',
      () async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.customDuas: 10,
    });

    final tracker = DuaTracker();
    await tracker.initialize();

    expect(tracker.isInitialized, isTrue);
    expect(tracker.customDuas, isEmpty);
    expect(tracker.loadError, isNotNull);
  });
}

Dua _dua(String id, String title) => Dua(
      id: id,
      title: title,
      arabicText: 'اللَّهُمَّ',
      transliteration: 'Allahumma',
      translation: 'O Allah',
      category: 'Personal',
    );
