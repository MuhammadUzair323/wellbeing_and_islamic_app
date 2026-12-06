import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/domain/focus_session.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/presentation/focus_dashboard_page.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/presentation/focus_goal_settings_widget.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/presentation/session_history_page.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/trackers/focus_session_tracker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'dashboard shows productivity, goal, completion and streak insights',
      (tester) async {
    final tracker = await _trackerWithSessions();
    await tracker.setDailyGoal(60);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tracker,
        child: const MaterialApp(home: FocusDashboardPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Productivity trends'), findsOneWidget);
    expect(find.text('1 completed'), findsOneWidget);
    expect(find.text('1 abandoned'), findsOneWidget);
    expect(find.text('42% of 60 min goal'), findsOneWidget);
    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    expect(find.text('1 completed'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('history status filter distinguishes abandoned sessions',
      (tester) async {
    final tracker = await _trackerWithSessions();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tracker,
        child: const MaterialApp(home: SessionHistoryPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Finished deep work'), findsOneWidget);
    expect(find.text('Interrupted review'), findsOneWidget);
    await tester.tap(find.text('All status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abandoned').last);
    await tester.pumpAndSettle();

    expect(find.text('Interrupted review'), findsOneWidget);
    expect(find.text('Finished deep work'), findsNothing);
    expect(find.text('No matching sessions'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('goal settings validate, save, and clear the daily target',
      (tester) async {
    final tracker = FocusSessionTracker();
    await tracker.initialize();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tracker,
        child:
            const MaterialApp(home: Scaffold(body: FocusGoalSettingsWidget())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '1500');
    await tester.tap(find.text('Save goal'));
    await tester.pumpAndSettle();
    expect(tracker.dailyGoal, 0);
    expect(find.text('Enter a value from 0 to 1,440.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '75');
    await tester.tap(find.text('Save goal'));
    await tester.pumpAndSettle();
    expect(tracker.dailyGoal, 75);

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(tracker.dailyGoal, 0);
    expect(tester.takeException(), isNull);
  });
}

Future<FocusSessionTracker> _trackerWithSessions() async {
  final tracker = FocusSessionTracker();
  await tracker.initialize();
  final now = DateTime.now();
  await tracker.addSession(
    FocusSession(
      id: 'completed',
      startTime: now,
      durationMinutes: 25,
      label: 'Finished deep work',
    ),
  );
  await tracker.addSession(
    FocusSession(
      id: 'abandoned',
      startTime: now.subtract(const Duration(minutes: 30)),
      durationMinutes: 35,
      label: 'Interrupted review',
      isCompleted: false,
    ),
  );
  return tracker;
}
