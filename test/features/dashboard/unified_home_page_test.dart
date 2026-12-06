import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/features/dashboard/presentation/unified_home_page.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/trackers/focus_session_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/charity_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/dhikr_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/dua_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/fasting_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/prayer_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/quran_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/mood_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/routine_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/wellbeing/trackers/screen_time_tracker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('dashboard links focus and wellbeing summaries to destinations',
      (tester) async {
    final focus = FocusSessionTracker();
    final prayer = PrayerTracker();
    final quran = QuranTracker();
    final dhikr = DhikrTracker();
    final duas = DuaTracker();
    final fasting = FastingTracker();
    final charity = CharityTracker();
    final mood = MoodTracker();
    final routines = RoutineTracker();
    final screenTime = ScreenTimeTracker();
    await Future.wait([
      focus.initialize(),
      prayer.loadForDate(DateTime.now()),
      quran.initialize(),
      dhikr.initialize(),
      duas.initialize(),
      fasting.initialize(),
      charity.initialize(),
      mood.initialize(),
      routines.initialize(),
      screenTime.initialize(),
    ]);

    var focusOpened = false;
    var wellbeingOpened = false;
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: focus),
          ChangeNotifierProvider.value(value: prayer),
          ChangeNotifierProvider.value(value: quran),
          ChangeNotifierProvider.value(value: dhikr),
          ChangeNotifierProvider.value(value: duas),
          ChangeNotifierProvider.value(value: fasting),
          ChangeNotifierProvider.value(value: charity),
          ChangeNotifierProvider.value(value: mood),
          ChangeNotifierProvider.value(value: routines),
          ChangeNotifierProvider.value(value: screenTime),
        ],
        child: MaterialApp(
          home: UnifiedHomePage(
            onOpenFocus: () => focusOpened = true,
            onOpenWellbeing: () => wellbeingOpened = true,
            onOpenIslamic: () {},
          ),
        ),
      ),
    );

    expect(find.text('Build a day that supports you.'), findsOneWidget);
    expect(find.text('Prayers'), findsOneWidget);
    await tester.tap(find.text('Focus').first);
    expect(focusOpened, isTrue);
    await tester.tap(find.text('Mood & energy'));
    expect(wellbeingOpened, isTrue);
  });
}
