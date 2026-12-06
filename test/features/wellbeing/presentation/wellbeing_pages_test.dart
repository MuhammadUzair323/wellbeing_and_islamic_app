import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/domain/mood_entry.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/domain/routine_habit.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/presentation/mood_journal_page.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/presentation/routine_page.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/presentation/screen_time_page.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/presentation/wellbeing_dashboard_page.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/mood_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/routine_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/screen_time_tracker.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('dashboard keeps mood, routines and screen wellbeing reachable',
      (tester) async {
    final mood = MoodTracker();
    final routines = RoutineTracker();
    final screenTime = ScreenTimeTracker();
    await Future.wait([
      mood.initialize(),
      routines.initialize(),
      screenTime.initialize(),
    ]);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: mood),
          ChangeNotifierProvider.value(value: routines),
          ChangeNotifierProvider.value(value: screenTime),
        ],
        child: const MaterialApp(home: WellbeingDashboardPage()),
      ),
    );
    expect(find.text('Daily check-in'), findsOneWidget);

    await tester.tap(find.text('Routines'));
    await tester.pumpAndSettle();
    expect(find.text('Morning Routine'), findsOneWidget);
    expect(find.text('Fajr Prayer'), findsOneWidget);

    await tester.tap(find.text('Screen time'));
    await tester.pumpAndSettle();
    expect(find.text('Daily screen-break goal'), findsOneWidget);
    expect(find.text('Screen breaks · last 7 days'), findsOneWidget);
  });

  testWidgets('mood range filter reveals older gratitude journal entries',
      (tester) async {
    final tracker = MoodTracker();
    await tracker.initialize();
    final now = DateTime.now();
    await tracker.addEntry(
      MoodEntry(
        id: 'older',
        date: DateTime(now.year, now.month, now.day - 40),
        mood: 1,
        energy: 2,
        gratitudeList: const ['Quiet morning'],
      ),
    );
    await tracker.addEntry(
      MoodEntry(
        id: 'today',
        date: now,
        mood: 5,
        energy: 4,
        gratitudeList: const ['Family'],
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tracker,
        child: const MaterialApp(home: MoodJournalPage()),
      ),
    );
    expect(find.textContaining('Very Low'), findsNothing);
    expect(find.textContaining('Very High'), findsOneWidget);

    await tester.tap(find.text('All history'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Very Low'), findsOneWidget);
    expect(find.text('Recent 30-day mood and energy trend'), findsOneWidget);
  });

  testWidgets('guided journal prompt is stored with its reflection',
      (tester) async {
    final tracker = MoodTracker();
    await tracker.initialize();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tracker,
        child: const MaterialApp(home: MoodJournalPage()),
      ),
    );

    await tester.tap(find.text('Daily check-in'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Choose a prompt (optional)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose a prompt (optional)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(JournalPrompt.gratitude.text).last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'I appreciated an encouraging conversation.',
    );
    await tester.tap(find.text('Save check-in'));
    await tester.pumpAndSettle();

    expect(tracker.getTodaysEntry()?.promptTitle, JournalPrompt.gratitude.text);
    expect(
      tracker.getTodaysEntry()?.promptResponse,
      'I appreciated an encouraging conversation.',
    );
    final restoredTracker = MoodTracker();
    await restoredTracker.initialize();
    expect(
      restoredTracker.getTodaysEntry()?.promptTitle,
      JournalPrompt.gratitude.text,
    );
  });

  testWidgets('routine completion buttons log progress for the selected day',
      (tester) async {
    final tracker = RoutineTracker();
    await tracker.initialize();
    for (final routine in tracker.routines) {
      await tracker.deleteRoutine(routine.id);
    }
    final today = DateTime.now();
    await tracker.addRoutine(
      Routine(
        id: 'one-day',
        name: 'Today only',
        habits: [
          Habit(
            id: 'today-only',
            title: 'Today only',
            icon: Icons.check_circle_outline,
            color: Colors.teal,
            weekdays: [today.weekday],
          ),
        ],
      ),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tracker,
        child: const MaterialApp(home: RoutinePage()),
      ),
    );

    await tester.tap(find.byTooltip('Increase Today only'));
    await tester.pumpAndSettle();
    expect(find.text('1/1'), findsOneWidget);
    expect(tracker.getTodaysCompletedCount(), 1);

    await tester.tap(find.byTooltip('Previous day'));
    await tester.pumpAndSettle();
    final nextDayButton = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Increase Today only'),
        matching: find.byType(IconButton),
      ),
    );
    expect(nextDayButton.onPressed, isNull);
  });

  testWidgets(
      'screen-time check-in records breaks and completed wind-down steps',
      (tester) async {
    final tracker = ScreenTimeTracker();
    await tracker.initialize();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tracker,
        child: const MaterialApp(home: ScreenTimePage()),
      ),
    );

    await tester.tap(find.text('Log screen break'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add a screen break'));
    await tester.tap(find.text('No screens 30 min before bed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save check-in'));
    await tester.pumpAndSettle();

    final log = tracker.getTodaysLog()!;
    expect(log.screenBreaksCompleted, 1);
    expect(log.completedWindDownItems, ['noScreens30Min']);
    expect(log.windDownCompleted, isFalse);
    expect(find.textContaining('1 breaks'), findsOneWidget);
  });
}
