import 'focus_session.dart';

enum FocusTrendPeriod { week, month }

class FocusPeriodStats {
  const FocusPeriodStats({
    required this.completedSessions,
    required this.abandonedSessions,
    required this.completedFocusMinutes,
    required this.interruptions,
  });

  final int completedSessions;
  final int abandonedSessions;
  final int completedFocusMinutes;
  final int interruptions;

  int get totalSessions => completedSessions + abandonedSessions;

  double get completionRate =>
      totalSessions == 0 ? 0 : completedSessions / totalSessions;

  double get averageFocusMinutes =>
      completedSessions == 0 ? 0 : completedFocusMinutes / completedSessions;

  factory FocusPeriodStats.fromSessions(Iterable<FocusSession> sessions) {
    var completed = 0;
    var abandoned = 0;
    var minutes = 0;
    var interruptions = 0;
    for (final session in sessions) {
      if (session.sessionType != SessionType.focus) continue;
      interruptions += session.interruptionCount;
      if (session.isCompleted) {
        completed++;
        minutes += session.durationMinutes;
      } else {
        abandoned++;
      }
    }
    return FocusPeriodStats(
      completedSessions: completed,
      abandonedSessions: abandoned,
      completedFocusMinutes: minutes,
      interruptions: interruptions,
    );
  }
}

class FocusTrendBucket {
  const FocusTrendBucket({
    required this.start,
    required this.endExclusive,
    required this.stats,
  });

  final DateTime start;
  final DateTime endExclusive;
  final FocusPeriodStats stats;

  bool contains(DateTime date) {
    final local = date.toLocal();
    return !local.isBefore(start) && local.isBefore(endExclusive);
  }
}

class FocusAnalytics {
  const FocusAnalytics._();

  static List<FocusTrendBucket> weeklyTrend(
    Iterable<FocusSession> sessions, {
    DateTime? now,
  }) {
    final today = _localDate(now ?? DateTime.now());
    return List.generate(7, (index) {
      final start = DateTime(today.year, today.month, today.day - 6 + index);
      final end = DateTime(start.year, start.month, start.day + 1);
      return _bucket(sessions, start, end);
    });
  }

  static List<FocusTrendBucket> monthlyTrend(
    Iterable<FocusSession> sessions, {
    DateTime? now,
    int monthCount = 6,
  }) {
    if (monthCount < 1 || monthCount > 24) {
      throw ArgumentError.value(monthCount, 'monthCount', 'Must be 1–24.');
    }
    final current = now ?? DateTime.now();
    final today = _localDate(current);
    final firstMonth = DateTime(today.year, today.month - monthCount + 1);
    return List.generate(monthCount, (index) {
      final start = DateTime(firstMonth.year, firstMonth.month + index);
      final end = DateTime(start.year, start.month + 1);
      return _bucket(sessions, start, end);
    });
  }

  static FocusPeriodStats summary(Iterable<FocusSession> sessions) =>
      FocusPeriodStats.fromSessions(sessions);

  static FocusTrendBucket _bucket(
    Iterable<FocusSession> sessions,
    DateTime start,
    DateTime end,
  ) {
    return FocusTrendBucket(
      start: start,
      endExclusive: end,
      stats: FocusPeriodStats.fromSessions(
        sessions.where((session) {
          final localStart = session.startTime.toLocal();
          return session.sessionType == SessionType.focus &&
              !localStart.isBefore(start) &&
              localStart.isBefore(end);
        }),
      ),
    );
  }

  static DateTime _localDate(DateTime date) {
    final local = date.toLocal();
    return DateTime(local.year, local.month, local.day);
  }
}
