import 'dart:math' as math;

enum QuranReadingPlanStatus { active, paused, completed }

class QuranReadingPlan {
  QuranReadingPlan({
    required this.id,
    required this.title,
    required this.startPage,
    required this.endPage,
    required this.startedAt,
    required this.targetDays,
    int? currentPage,
    this.status = QuranReadingPlanStatus.active,
    this.lastProgressAt,
  }) : currentPage = currentPage ?? startPage - 1 {
    _validate();
  }

  final String id;
  final String title;
  final int startPage;
  final int endPage;
  final int currentPage;
  final DateTime startedAt;
  final int targetDays;
  final QuranReadingPlanStatus status;
  final DateTime? lastProgressAt;

  int get totalPages => endPage - startPage + 1;
  int get pagesCompleted => math.max(0, currentPage - startPage + 1);
  int get pagesRemaining => math.max(0, endPage - currentPage);
  double get progress => pagesCompleted / totalPages;
  int get plannedPagesPerDay => (totalPages / targetDays).ceil();

  bool get isActive => status == QuranReadingPlanStatus.active;
  bool get isCompleted => status == QuranReadingPlanStatus.completed;

  int daysElapsed({DateTime? asOf}) {
    final today = _dateOnly(asOf ?? DateTime.now());
    final start = _dateOnly(startedAt);
    if (today.isBefore(start)) return 0;
    return today.difference(start).inDays + 1;
  }

  int daysRemaining({DateTime? asOf}) =>
      math.max(0, targetDays - daysElapsed(asOf: asOf));

  int get pagesDueToday => pagesDueBy(DateTime.now());

  int pagesDueBy(DateTime date) {
    if (status != QuranReadingPlanStatus.active) return 0;
    final elapsed = daysElapsed(asOf: date);
    if (elapsed == 0) return 0;
    final targetThroughPage = math.min(
      endPage,
      startPage -
          1 +
          (totalPages * math.min(elapsed, targetDays) / targetDays).ceil(),
    );
    return math.max(0, targetThroughPage - currentPage);
  }

  int recommendedPagesPerDay({DateTime? asOf}) {
    if (!isActive || pagesRemaining == 0) return 0;
    final remainingDays = daysRemaining(asOf: asOf);
    if (remainingDays == 0) return pagesRemaining;
    return (pagesRemaining / remainingDays).ceil();
  }

  QuranReadingPlan recordThroughPage(
    int page, {
    DateTime? recordedAt,
  }) {
    if (!isActive) {
      throw StateError('Only an active reading plan can record progress.');
    }
    if (page <= currentPage || page > endPage) {
      throw ArgumentError.value(
        page,
        'page',
        'Progress must advance beyond the current page and not exceed $endPage.',
      );
    }
    return copyWith(
      currentPage: page,
      status: page == endPage
          ? QuranReadingPlanStatus.completed
          : QuranReadingPlanStatus.active,
      lastProgressAt: recordedAt ?? DateTime.now(),
    );
  }

  QuranReadingPlan pause() {
    if (!isActive) return this;
    return copyWith(status: QuranReadingPlanStatus.paused);
  }

  QuranReadingPlan resume() {
    if (status != QuranReadingPlanStatus.paused) return this;
    return copyWith(status: QuranReadingPlanStatus.active);
  }

  QuranReadingPlan copyWith({
    String? id,
    String? title,
    int? startPage,
    int? endPage,
    int? currentPage,
    DateTime? startedAt,
    int? targetDays,
    QuranReadingPlanStatus? status,
    DateTime? lastProgressAt,
    bool clearLastProgressAt = false,
  }) {
    return QuranReadingPlan(
      id: id ?? this.id,
      title: title ?? this.title,
      startPage: startPage ?? this.startPage,
      endPage: endPage ?? this.endPage,
      currentPage: currentPage ?? this.currentPage,
      startedAt: startedAt ?? this.startedAt,
      targetDays: targetDays ?? this.targetDays,
      status: status ?? this.status,
      lastProgressAt:
          clearLastProgressAt ? null : lastProgressAt ?? this.lastProgressAt,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'startPage': startPage,
        'endPage': endPage,
        'currentPage': currentPage,
        'startedAt': _dateOnly(startedAt).toIso8601String(),
        'targetDays': targetDays,
        'status': status.name,
        'lastProgressAt': lastProgressAt?.toIso8601String(),
      };

  factory QuranReadingPlan.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String?;
    final status = QuranReadingPlanStatus.values.where(
      (candidate) => candidate.name == statusName,
    );
    if (status.isEmpty) {
      throw const FormatException('Unknown Quran reading plan status.');
    }
    final rawLastProgress = json['lastProgressAt'];
    if (rawLastProgress != null && rawLastProgress is! String) {
      throw const FormatException('Invalid Quran plan progress date.');
    }
    return QuranReadingPlan(
      id: json['id'] as String,
      title: json['title'] as String,
      startPage: json['startPage'] as int,
      endPage: json['endPage'] as int,
      currentPage: json['currentPage'] as int?,
      startedAt: DateTime.parse(json['startedAt'] as String),
      targetDays: json['targetDays'] as int,
      status: status.first,
      lastProgressAt:
          rawLastProgress == null ? null : DateTime.parse(rawLastProgress),
    );
  }

  void _validate() {
    if (id.trim().isEmpty || id.length > 120) {
      throw ArgumentError.value(id, 'id', 'Plan ID must contain 1–120 chars.');
    }
    if (title.trim().isEmpty || title.length > 100) {
      throw ArgumentError.value(
        title,
        'title',
        'Plan title must contain 1–100 characters.',
      );
    }
    if (startPage < 1 ||
        startPage > 604 ||
        endPage < startPage ||
        endPage > 604) {
      throw ArgumentError(
        'Reading plan pages must be an inclusive range from 1 to 604.',
      );
    }
    if (currentPage < startPage - 1 || currentPage > endPage) {
      throw ArgumentError.value(
        currentPage,
        'currentPage',
        'Current page must be within the plan range.',
      );
    }
    if (targetDays < 1 || targetDays > 3650) {
      throw ArgumentError.value(
        targetDays,
        'targetDays',
        'Plan duration must be from 1 to 3,650 days.',
      );
    }
    if (status == QuranReadingPlanStatus.completed && currentPage != endPage) {
      throw ArgumentError(
        'A plan is complete only after its final page is reached.',
      );
    }
    if (status != QuranReadingPlanStatus.completed && currentPage == endPage) {
      throw ArgumentError(
        'A plan that reached its final page must be marked complete.',
      );
    }
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
