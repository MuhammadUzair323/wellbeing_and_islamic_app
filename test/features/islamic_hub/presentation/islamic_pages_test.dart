import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/islamic_models.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/presentation/sunnah_fasting_page.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/fasting_tracker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('typing fasting notes does not create an entry until saved',
      (tester) async {
    final tracker = FastingTracker();
    await tracker.initialize();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tracker,
        child: const MaterialApp(home: SunnahFastingPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add fasting log'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Notes (optional)'),
      'Fasted today',
    );
    await tester.pump();
    expect(tracker.fastingLogs, isEmpty);

    await tester.tap(find.widgetWithText(FilledButton, 'Add log'));
    await tester.pumpAndSettle();
    expect(find.text('Please select a type.'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<FastingType>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ashura (10th Muharram)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Add log'));
    await tester.pumpAndSettle();

    expect(tracker.fastingLogs, hasLength(1));
    expect(tracker.fastingLogs.single.notes, 'Fasted today');
    expect(find.text('Fasting log added.'), findsOneWidget);
  });
}
