class AppConfig {
  AppConfig._();

  /// Compile-time default edition used on first launch.
  ///
  /// The runtime value is owned exclusively by `AppSettingsTracker` and
  /// persisted in SharedPreferences. UI code must read the tracker (via
  /// `context.watch`) instead of this flag, so the Settings toggle is the
  /// single source of truth at runtime.
  static const bool defaultIslamicEdition = true;
}
