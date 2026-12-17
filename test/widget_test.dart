import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import 'package:wellbeing_and_islamic_app/main.dart';

void main() {
  group('Dual edition navigation', () {
    testWidgets('shows both tabs in Islamic edition', (tester) async {
      SharedPreferences.setMockInitialValues(
        {StorageKeys.isIslamicEdition: true},
      );

      await tester.pumpWidget(const WellbeingApp());
      await tester.pumpAndSettle();

      expect(find.text('Build a day that supports you.'), findsOneWidget);
      expect(find.text('Focus Engine'), findsAtLeastNWidgets(1));
      expect(find.text('Islamic Hub'), findsOneWidget);

      await tester.tap(find.byTooltip('Settings and backup'));
      await tester.pumpAndSettle();
      expect(find.text('Private data backup'), findsOneWidget);
    });

    testWidgets('hides Islamic tab in universal edition', (tester) async {
      SharedPreferences.setMockInitialValues(
        {StorageKeys.isIslamicEdition: false},
      );

      await tester.pumpWidget(const WellbeingApp());
      await tester.pumpAndSettle();

      expect(find.byType(BottomNavigationBar), findsOneWidget);
      expect(find.text('Focus Engine'), findsAtLeastNWidgets(1));
      expect(find.text('Islamic Hub'), findsNothing);
    });
  });
}
