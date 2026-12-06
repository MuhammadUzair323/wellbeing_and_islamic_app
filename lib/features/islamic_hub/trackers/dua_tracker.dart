import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/dua.dart';

class DuaTracker extends ChangeNotifier {
  List<String> _favoriteIds = [];
  List<Dua> _customDuas = [];
  bool _initialized = false;
  String? _loadError;

  bool get isInitialized => _initialized;
  String? get loadError => _loadError;
  List<String> get favoriteIds => List.unmodifiable(_favoriteIds);
  List<Dua> get customDuas {
    final result = [..._customDuas]..sort((first, second) =>
        first.title.toLowerCase().compareTo(second.title.toLowerCase()));
    return List.unmodifiable(result);
  }

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final favoriteData = prefs.get(StorageKeys.favoriteDuas);
      if (favoriteData is List) {
        _favoriteIds = favoriteData
            .whereType<String>()
            .map((id) => id.trim())
            .where((id) => id.isNotEmpty)
            .toSet()
            .toList();
      }

      final customData = prefs.get(StorageKeys.customDuas);
      if (customData is String) {
        try {
          final decoded = jsonDecode(customData);
          if (decoded is List) {
            final ids = <String>{};
            var skippedRows = 0;
            for (final value in decoded) {
              try {
                if (value is! Map<String, dynamic>) {
                  throw const FormatException(
                      'A custom dua must be an object.');
                }
                final dua = Dua.fromJson(value);
                _validateCustomDua(dua);
                if (ids.add(dua.id)) {
                  _customDuas.add(dua);
                } else {
                  skippedRows++;
                }
              } on FormatException catch (error) {
                skippedRows++;
                debugPrint('Skipping invalid custom dua: $error');
              } on TypeError catch (error) {
                skippedRows++;
                debugPrint('Skipping invalid custom dua: $error');
              } on ArgumentError catch (error) {
                skippedRows++;
                debugPrint('Skipping invalid custom dua: $error');
              }
            }
            if (skippedRows > 0) {
              _loadError =
                  '$skippedRows invalid personal ${skippedRows == 1 ? 'dua was' : 'duas were'} skipped.';
            }
          } else {
            _loadError = 'Stored personal duas have an invalid format.';
            debugPrint('Unable to decode custom duas: expected a list.');
          }
        } on FormatException catch (error) {
          _loadError = 'Stored personal duas could not be decoded.';
          debugPrint('Unable to decode custom duas: $error');
        }
      } else if (customData != null) {
        _loadError = 'Stored personal duas have an invalid format.';
      }
    } catch (error) {
      _loadError ??= 'Dua collection could not be loaded. Please try again.';
      debugPrint('Unable to initialize dua tracker: $error');
    }
    _initialized = true;
    notifyListeners();
  }

  bool isFavorite(String duaId) => _favoriteIds.contains(duaId);
  bool isCustomDua(String duaId) => _customDuas.any((dua) => dua.id == duaId);

  Future<void> toggleFavorite(String duaId) async {
    if (duaId.trim().isEmpty) {
      throw ArgumentError.value(duaId, 'duaId', 'Dua ID cannot be empty.');
    }
    final updated = [..._favoriteIds];
    if (updated.contains(duaId)) {
      updated.remove(duaId);
    } else {
      updated.add(duaId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(StorageKeys.favoriteDuas, updated);
    _favoriteIds = updated;
    notifyListeners();
  }

  Future<void> addCustomDua(Dua dua) async {
    _validateCustomDua(dua);
    if (_customDuas.any((existing) => existing.id == dua.id)) {
      throw ArgumentError.value(
        dua.id,
        'dua.id',
        'Custom dua IDs must be unique.',
      );
    }
    await _replaceCustomDuas([..._customDuas, dua]);
  }

  Future<void> updateCustomDua(Dua dua) async {
    _validateCustomDua(dua);
    final index = _customDuas.indexWhere((existing) => existing.id == dua.id);
    if (index == -1) return;
    final updated = [..._customDuas]..[index] = dua;
    await _replaceCustomDuas(updated);
  }

  Future<void> deleteCustomDua(String duaId) async {
    if (!_customDuas.any((dua) => dua.id == duaId)) return;
    await _replaceCustomDuas(
      _customDuas.where((dua) => dua.id != duaId).toList(),
    );
    if (_favoriteIds.contains(duaId)) {
      final updatedFavorites =
          _favoriteIds.where((favoriteId) => favoriteId != duaId).toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(StorageKeys.favoriteDuas, updatedFavorites);
      _favoriteIds = updatedFavorites;
      notifyListeners();
    }
  }

  void _validateCustomDua(Dua dua) {
    if (dua.id.trim().isEmpty ||
        dua.title.trim().isEmpty ||
        dua.arabicText.trim().isEmpty ||
        dua.transliteration.trim().isEmpty ||
        dua.translation.trim().isEmpty ||
        dua.category.trim().isEmpty) {
      throw ArgumentError('Custom duas require all fields to be non-empty.');
    }
    if (dua.title.length > 100 ||
        dua.arabicText.length > 2000 ||
        dua.transliteration.length > 500 ||
        dua.translation.length > 1200 ||
        dua.category.length > 40) {
      throw ArgumentError('A custom dua field exceeds its allowed length.');
    }
  }

  Future<void> _replaceCustomDuas(List<Dua> duas) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      StorageKeys.customDuas,
      jsonEncode(duas.map((dua) => dua.toJson()).toList()),
    );
    _customDuas = duas;
    notifyListeners();
  }
}
