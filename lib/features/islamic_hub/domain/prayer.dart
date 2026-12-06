import 'package:flutter/material.dart';

/// The various types of prayers (Obligatory, Sunnah, Nafl).
enum Prayer {
  fajr,
  dhuhr,
  asr,
  maghrib,
  isha,
  tahajjud,
  ishraq,
  duha,
  witr,
}

/// Metadata for each [Prayer] kept in a single, modular extension.
extension PrayerX on Prayer {
  /// Human readable name.
  String get label {
    switch (this) {
      case Prayer.fajr:
        return 'Fajr';
      case Prayer.dhuhr:
        return 'Dhuhr';
      case Prayer.asr:
        return 'Asr';
      case Prayer.maghrib:
        return 'Maghrib';
      case Prayer.isha:
        return 'Isha';
      case Prayer.tahajjud:
        return 'Tahajjud';
      case Prayer.ishraq:
        return 'Ishraq';
      case Prayer.duha:
        return 'Duha';
      case Prayer.witr:
        return 'Witr';
    }
  }

  /// Whether the prayer is one of the five obligatory daily prayers.
  bool get isObligatory {
    switch (this) {
      case Prayer.fajr:
      case Prayer.dhuhr:
      case Prayer.asr:
      case Prayer.maghrib:
      case Prayer.isha:
        return true;
      default:
        return false;
    }
  }

  /// Short descriptive time-of-day hint shown on the card.
  String get timeHint {
    switch (this) {
      case Prayer.fajr:
        return 'Pre-dawn';
      case Prayer.dhuhr:
        return 'Noon';
      case Prayer.asr:
        return 'Afternoon';
      case Prayer.maghrib:
        return 'Sunset';
      case Prayer.isha:
        return 'Night';
      case Prayer.tahajjud:
        return 'Late Night (Sunnah)';
      case Prayer.ishraq:
        return 'Post-Sunrise (Nafl)';
      case Prayer.duha:
        return 'Forenoon (Nafl)';
      case Prayer.witr:
        return 'After Isha (Sunnah/Wajib)';
    }
  }

  /// Material icon used on the prayer card.
  IconData get icon {
    switch (this) {
      case Prayer.fajr:
        return Icons.brightness_3_outlined;
      case Prayer.dhuhr:
        return Icons.light_mode_outlined;
      case Prayer.asr:
        return Icons.wb_sunny_outlined;
      case Prayer.maghrib:
        return Icons.brightness_5_outlined;
      case Prayer.isha:
        return Icons.nights_stay_outlined;
      case Prayer.tahajjud:
        return Icons.auto_awesome;
      case Prayer.ishraq:
        return Icons.wb_twilight;
      case Prayer.duha:
        return Icons.sunny;
      case Prayer.witr:
        return Icons.star;
    }
  }
}
