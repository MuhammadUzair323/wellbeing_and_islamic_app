import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import 'package:wellbeing_and_islamic_app/main.dart';

void main() {
  group('Dual edition navigation', () {
    testWidgets('shows both tabs in Islamic edition', (tester) async {
      SharedPreferences.setMockInitialValues(
        {
          StorageKeys.isIslamicEdition: true,
          StorageKeys.hasSeenOnboarding: true,
        },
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
        {
          StorageKeys.isIslamicEdition: false,
          StorageKeys.hasSeenOnboarding: true,
        },
      );

      await tester.pumpWidget(const WellbeingApp());
      await tester.pumpAndSettle();

      expect(find.byType(BottomNavigationBar), findsOneWidget);
      expect(find.text('Focus Engine'), findsAtLeastNWidgets(1));
      expect(find.text('Islamic Hub'), findsNothing);
    });

    testWidgets('shows onboarding on first launch', (tester) async {
      SharedPreferences.setMockInitialValues(
        {
          StorageKeys.isIslamicEdition: true,
          StorageKeys.hasSeenOnboarding: false,
        },
      );

      await tester.pumpWidget(const WellbeingApp());
      await tester.pumpAndSettle();

      // The onboarding flow should be visible on first launch
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      // Tap Skip to bypass onboarding
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      // After skipping onboarding, the dashboard should be visible
      expect(find.text('Build a day that supports you.'), findsOneWidget);
    });

    testWidgets('charity empty state renders without overflow', (tester) async {
      SharedPreferences.setMockInitialValues(
        {
          StorageKeys.isIslamicEdition: true,
          StorageKeys.hasSeenOnboarding: true,
        },
      );

      await tester.pumpWidget(const WellbeingApp());
      await tester.pumpAndSettle();

      // Navigate to Islamic Hub
      await tester.tap(find.text('Islamic Hub').last);
      await tester.pumpAndSettle();

      // Navigate to Charity tab
      await tester.tap(find.text('Charity'));
      await tester.pumpAndSettle();

      // The empty state should render without overflow
      expect(find.text('No charity entries yet'), findsOneWidget);
      expect(find.text('Record a gift to keep a private giving history.'),
          findsOneWidget);
    });
  });
}
