import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/app_config.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/islamic_models.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/dhikr/dhikr_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/dua/dua_library_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/islamic_analytics_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/islamic_hub_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/quran/quran_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/quran/quran_reading_plans_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/charity_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/dhikr_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/dua_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/fasting_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/prayer_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/quran_tracker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Quran reading form saves study location and reflection',
      (tester) async {
    final tracker = QuranTracker();
    await tracker.initialize();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tracker,
        child: const MaterialApp(home: QuranPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log reading'));
    await tester.pumpAndSettle();
    await _enterField(tester, 'Pages read', '4');
    await _enterField(tester, 'Surah (optional)', 'Al-Kahf');
    await _enterField(tester, 'Juz (1–30)', '15');
    await _enterField(tester, 'Furthest page', '290');
    await _enterField(tester, 'Personal reflection (optional)', 'Be grateful.');
    await tester.tap(find.widgetWithText(FilledButton, 'Save log'));
    await tester.pumpAndSettle();

    expect(tracker.logs, hasLength(1));
    expect(tracker.logs.single.surahName, 'Al-Kahf');
    expect(tracker.logs.single.juzNumber, 15);
    expect(tracker.logs.single.lastPageRead, 290);
    expect(tracker.logs.single.reflection, 'Be grateful.');
    expect(find.text('Study progress'), findsOneWidget);
    expect(find.textContaining('Reflection: Be grateful.'), findsOneWidget);
  });

  testWidgets('reading plans save daily progress and complete at the end page',
      (tester) async {
    final tracker = QuranTracker();
    await tracker.initialize();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tracker,
        child: const MaterialApp(home: QuranReadingPlansPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('New plan'));
    await tester.pumpAndSettle();
    await _enterField(tester, 'Plan name', 'Three page plan');
    await _enterField(tester, 'Start page', '10');
    await _enterField(tester, 'End page', '12');
    await _enterField(tester, 'Target duration (days)', '3');
    await tester.tap(find.widgetWithText(FilledButton, 'Create plan'));
    await tester.pumpAndSettle();

    expect(tracker.readingPlans, hasLength(1));
    expect(find.text('Three page plan'), findsOneWidget);
    await tester.tap(find.text('Record pages'));
    await tester.pumpAndSettle();
    await _enterField(tester, 'Completed through page', '11');
    await tester.tap(find.widgetWithText(FilledButton, 'Save progress'));
    await tester.pumpAndSettle();
    expect(tracker.readingPlans.single.currentPage, 11);

    await tester.tap(find.text('Record pages'));
    await tester.pumpAndSettle();
    await _enterField(tester, 'Completed through page', '12');
    await tester.tap(find.widgetWithText(FilledButton, 'Save progress'));
    await tester.pumpAndSettle();
    expect(tracker.readingPlans.single.isCompleted, isTrue);
    expect(find.text('Completed · 3 pages read'), findsOneWidget);
  });

  testWidgets('Quran page shows loading and malformed-history notice',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.quranLogs: 'invalid-json',
    });
    final tracker = QuranTracker();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tracker,
        child: const MaterialApp(home: QuranPage()),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tracker.initialize();
    await tester.pumpAndSettle();
    expect(find.text('Reading data notice'), findsOneWidget);
    expect(find.text('Start your reading log'), findsOneWidget);
  });

  testWidgets('personal dua can be created, favorited, edited, and deleted',
      (tester) async {
    final tracker = DuaTracker();
    await tracker.initialize();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tracker,
        child: const MaterialApp(home: DuaLibraryPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add a personal dua'));
    await tester.pumpAndSettle();
    await _enterField(tester, 'Title', 'A personal supplication');
    await _enterField(tester, 'Arabic text', 'اللهم اهدني');
    await _enterField(tester, 'Transliteration', 'Allahumma ihdini');
    await _enterField(tester, 'Translation or meaning', 'Guide me, O Allah.');
    await _enterField(tester, 'Category', 'Personal');
    await tester.tap(find.widgetWithText(FilledButton, 'Save dua'));
    await tester.pumpAndSettle();

    expect(tracker.customDuas, hasLength(1));
    final dua = tracker.customDuas.single;
    await tester.tap(find.text('My duas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add to favorites'));
    await tester.pumpAndSettle();
    expect(tracker.isFavorite(dua.id), isTrue);

    await tester.tap(find.text('Favorites'));
    await tester.pumpAndSettle();
    expect(find.text('A personal supplication'), findsOneWidget);
    await tester.tap(find.text('My duas'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Personal dua actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit').last);
    await tester.pumpAndSettle();
    await _enterField(tester, 'Title', 'Updated supplication');
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await tester.pumpAndSettle();
    expect(tracker.customDuas.single.title, 'Updated supplication');

    await tester.tap(find.byTooltip('Personal dua actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(tracker.customDuas, isEmpty);
    expect(tracker.isFavorite(dua.id), isFalse);
  });

  testWidgets('custom Dhikr counters track goals and retain history on reset',
      (tester) async {
    final tracker = DhikrTracker();
    await tracker.initialize();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tracker,
        child: const MaterialApp(home: DhikrPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('New counter'));
    await tester.pumpAndSettle();
    await _enterField(tester, 'Name', 'Personal tasbih');
    await _enterField(tester, 'Daily target', '2');
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();
    expect(tracker.sessions.any((session) => session.name == 'Personal tasbih'),
        isTrue);

    await tester.tap(find.byTooltip('Add one Personal tasbih'));
    await tester.pumpAndSettle();
    expect(tracker.getCountForDate(DateTime.now()), 1);
    await tester.tap(find.byTooltip('Counter actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit target'));
    await tester.pumpAndSettle();
    await _enterField(tester, 'Daily target', '1');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Daily target reached'), findsOneWidget);

    await tester.tap(find.byTooltip('Counter actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset count'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
    await tester.pumpAndSettle();
    final custom = tracker.sessions
        .singleWhere((session) => session.name == 'Personal tasbih');
    expect(custom.count, 0);
    expect(custom.countForDate(DateTime.now()), 1);

    await tester.tap(find.byTooltip('Counter actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(tracker.sessions.any((session) => session.id == custom.id), isFalse);
  });

  testWidgets('Islamic insights handle empty data and report new entries',
      (tester) async {
    final prayer = PrayerTracker();
    final fasting = FastingTracker();
    final charity = CharityTracker();
    await prayer.loadForDate(DateTime.now());
    await fasting.initialize();
    await charity.initialize();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: prayer),
          ChangeNotifierProvider.value(value: fasting),
          ChangeNotifierProvider.value(value: charity),
        ],
        child: const MaterialApp(home: IslamicAnalyticsPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Obligatory prayers'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No fasts recorded in this period.'),
      300,
    );
    expect(find.text('No fasts recorded in this period.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No charity entries recorded in this period.'),
      300,
    );
    expect(find.text('No charity entries recorded in this period.'),
        findsOneWidget);

    final today = DateTime.now();
    await fasting.addFastingLog(
      FastingLog(
        id: 'fast-today',
        date: today,
        type: FastingType.mondayThursday,
        isCompleted: true,
      ),
    );
    await charity.addCharityLog(
      CharityLog(
        id: 'gift-today',
        date: today,
        type: 'Food',
        amount: 10,
        currency: 'USD',
        description: '',
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('1 completed · 1 logged'), 300);
    expect(find.text('1 completed · 1 logged'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('1 gift recorded'), 300);
    expect(find.text('1 gift recorded'), findsOneWidget);
    expect(find.text('USD10.00'), findsOneWidget);
  });

  testWidgets('Islamic Hub exposes the new analytics tab', (tester) async {
    AppConfig.isIslamicEdition = true;
    addTearDown(() => AppConfig.isIslamicEdition = true);
    final quran = QuranTracker();
    final dhikr = DhikrTracker();
    final duas = DuaTracker();
    final fasting = FastingTracker();
    final charity = CharityTracker();
    final prayer = PrayerTracker();
    await quran.initialize();
    await dhikr.initialize();
    await duas.initialize();
    await fasting.initialize();
    await charity.initialize();
    await prayer.loadForDate(DateTime.now());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: quran),
          ChangeNotifierProvider.value(value: dhikr),
          ChangeNotifierProvider.value(value: duas),
          ChangeNotifierProvider.value(value: fasting),
          ChangeNotifierProvider.value(value: charity),
          ChangeNotifierProvider.value(value: prayer),
        ],
        child: const MaterialApp(home: IslamicHubPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Insights'), findsOneWidget);
    await tester.ensureVisible(find.text('Insights'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    expect(find.text('Islamic Practice Insights'), findsOneWidget);
  });
}

Future<void> _enterField(
  WidgetTester tester,
  String label,
  String value,
) async {
  final field = find.widgetWithText(TextFormField, label);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
}
