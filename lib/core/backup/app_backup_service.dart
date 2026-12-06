import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';

class AppBackupException implements Exception {
  const AppBackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AppBackupImportResult {
  const AppBackupImportResult({
    required this.importedKeyCount,
    required this.exportedAt,
  });

  final int importedKeyCount;
  final DateTime exportedAt;
}

class AppBackupPreview {
  const AppBackupPreview({
    required this.keyCount,
    required this.exportedAt,
  });

  final int keyCount;
  final DateTime exportedAt;
}

class AppBackupService {
  static const _formatIdentifier = 'wellbeing_and_islamic_app_backup';
  static const _schemaVersion = 1;
  static const _maximumBackupLength = 10 * 1024 * 1024;
  static const _maximumEntries = 10000;

  Future<String> createBackupJson({DateTime? exportedAt}) async {
    final preferences = await SharedPreferences.getInstance();
    final values = _readManagedValues(preferences);
    final backup = const JsonEncoder.withIndent('  ').convert({
      'format': _formatIdentifier,
      'schemaVersion': _schemaVersion,
      'exportedAt': (exportedAt ?? DateTime.now()).toUtc().toIso8601String(),
      'data': values,
    });
    if (utf8.encode(backup).length > _maximumBackupLength) {
      throw const AppBackupException(
        'The backup is larger than the supported 10 MB limit.',
      );
    }
    return backup;
  }

  Future<AppBackupImportResult> importBackupJson(
    String content, {
    bool replaceExisting = true,
  }) async {
    _validateLength(content);
    final decoded = _decodeBackup(content);
    final preferences = await SharedPreferences.getInstance();
    final previous = _readManagedValues(preferences);
    final next =
        replaceExisting ? decoded.values : {...previous, ...decoded.values};

    try {
      await _replaceManagedValues(preferences, next);
    } catch (error, stackTrace) {
      try {
        await _replaceManagedValues(preferences, previous);
      } catch (rollbackError) {
        throw AppBackupException(
          'Import failed and rollback could not finish: $rollbackError',
        );
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
    return AppBackupImportResult(
      importedKeyCount: decoded.values.length,
      exportedAt: decoded.exportedAt,
    );
  }

  AppBackupPreview previewBackupJson(String content) {
    _validateLength(content);
    final decoded = _decodeBackup(content);
    return AppBackupPreview(
      keyCount: decoded.values.length,
      exportedAt: decoded.exportedAt,
    );
  }

  void _validateLength(String content) {
    if (content.length > _maximumBackupLength ||
        utf8.encode(content).length > _maximumBackupLength) {
      throw const AppBackupException(
        'The backup is larger than the supported 10 MB limit.',
      );
    }
  }

  Map<String, Object> _readManagedValues(
    SharedPreferences preferences,
  ) {
    final managedKeys = StorageKeys.exportableKeys.toSet();
    for (final key in preferences.getKeys()) {
      if (StorageKeys.isExportableDynamicKey(key)) {
        managedKeys.add(key);
      }
    }
    final values = <String, Object>{};
    for (final key in managedKeys) {
      final value = preferences.get(key);
      if (value == null) continue;
      final normalized = _normalizeValue(key, value);
      if (normalized == null || !_hasExpectedType(key, normalized)) {
        throw AppBackupException(
          'The stored value for "$key" has an unsupported type.',
        );
      }
      values[key] = normalized;
    }
    return values;
  }

  _DecodedBackup _decodeBackup(String content) {
    Object? root;
    try {
      root = jsonDecode(content);
    } on FormatException catch (error) {
      throw AppBackupException('Backup JSON is invalid: ${error.message}');
    }
    if (root is! Map<String, dynamic>) {
      throw const AppBackupException('The backup root must be a JSON object.');
    }
    if (root['format'] != _formatIdentifier ||
        root['schemaVersion'] != _schemaVersion) {
      throw const AppBackupException(
        'This backup format or schema version is not supported.',
      );
    }
    final exportedAtValue = root['exportedAt'];
    final exportedAt =
        exportedAtValue is String ? DateTime.tryParse(exportedAtValue) : null;
    if (exportedAt == null) {
      throw const AppBackupException('The backup export date is invalid.');
    }
    final rawData = root['data'];
    if (rawData is! Map<String, dynamic>) {
      throw const AppBackupException('Backup data must be a JSON object.');
    }
    if (rawData.length > _maximumEntries) {
      throw const AppBackupException(
        'The backup contains more entries than the supported limit.',
      );
    }
    final allowedKeys = StorageKeys.exportableKeys.toSet();
    final values = <String, Object>{};
    for (final entry in rawData.entries) {
      if (!_isManagedKey(entry.key, allowedKeys)) {
        throw AppBackupException(
          'The backup contains an unsupported setting key: ${entry.key}',
        );
      }
      final normalized = _normalizeValue(entry.key, entry.value);
      if (normalized == null || !_hasExpectedType(entry.key, normalized)) {
        throw AppBackupException(
          'The value for "${entry.key}" has an unsupported type.',
        );
      }
      values[entry.key] = normalized;
    }
    return _DecodedBackup(values: values, exportedAt: exportedAt.toUtc());
  }

  bool _isManagedKey(String key, Set<String> allowedKeys) =>
      allowedKeys.contains(key) || StorageKeys.isExportableDynamicKey(key);

  bool _hasExpectedType(String key, Object value) {
    if (StorageKeys.isPrayerDayKey(key)) return value is String;
    if (StorageKeys.isHabitStreakKey(key) || key == StorageKeys.favoriteDuas) {
      return value is List<String>;
    }
    if (key == StorageKeys.isIslamicEdition) return value is bool;
    if (key == StorageKeys.dailyGoalMinutes ||
        key == StorageKeys.quranDailyTarget ||
        key == StorageKeys.screenBreakDailyGoal) {
      return value is int;
    }
    return StorageKeys.exportableKeys.contains(key) && value is String;
  }

  Object? _normalizeValue(String key, Object value) {
    if (value is String || value is bool || value is int) return value;
    if (value is double) {
      if (!value.isFinite) {
        throw AppBackupException('The value for "$key" is not finite.');
      }
      return value;
    }
    if (value is List<String>) return List<String>.of(value);
    if (value is List) {
      if (value.every((item) => item is String)) {
        return value.cast<String>().toList(growable: false);
      }
      return null;
    }
    return null;
  }

  Future<void> _replaceManagedValues(
    SharedPreferences preferences,
    Map<String, Object> values,
  ) async {
    final current = _readManagedValues(preferences);
    for (final key in current.keys) {
      if (!values.containsKey(key)) {
        final removed = await preferences.remove(key);
        if (!removed) throw StateError('Could not remove backup key "$key".');
      }
    }
    for (final entry in values.entries) {
      final saved = switch (entry.value) {
        String value => await preferences.setString(entry.key, value),
        bool value => await preferences.setBool(entry.key, value),
        int value => await preferences.setInt(entry.key, value),
        double value => await preferences.setDouble(entry.key, value),
        List<String> value => await preferences.setStringList(entry.key, value),
        _ => false,
      };
      if (!saved) {
        throw StateError('Could not write backup key "${entry.key}".');
      }
    }
  }
}

class _DecodedBackup {
  const _DecodedBackup({required this.values, required this.exportedAt});

  final Map<String, Object> values;
  final DateTime exportedAt;
}
