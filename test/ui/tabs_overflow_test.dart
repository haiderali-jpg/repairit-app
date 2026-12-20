import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  for (final scale in <double>[1.0, 1.15]) {
    testWidgets(
      'All 4 tabs render without overflow at 360x800 (${scale}x text scale)',
      (tester) async {
        configurePhoneViewport(tester);
        final harness = await TestHarness.create();

        await tester.pumpWidget(harness.buildApp(textScale: scale));
        await tester.pumpAndSettle();

        // Diagnose tab (initial route)
        expect(find.text('Start photo triage'), findsOneWidget);
        expect(find.text('Safety first'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Roman Urdu + error code search in Diagnose
        await tester.enterText(find.byType(TextField).first, 'pankha');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.enterText(find.byType(TextField).first, 'UE');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Codes tab + normalized error code search
        await tester.tap(find.text('Codes'));
        await tester.pumpAndSettle();
        expect(find.text('Error codes'), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, 'e-06');
        await tester.pumpAndSettle();
        expect(find.text('E6'), findsWidgets);
        expect(tester.takeException(), isNull);

        // Log tab (empty state)
        await tester.tap(find.text('Log'));
        await tester.pumpAndSettle();
        expect(find.text('Estimated PKR saved'), findsOneWidget);
        await scrollToAndEnsureVisible(
          tester,
          find.text('No repairs logged yet'),
        );
        expect(find.text('No repairs logged yet'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Settings tab + seed sample log
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(find.text('Offline Demo Mode'), findsOneWidget);
        await scrollToAndEnsureVisible(
          tester,
          find.text('38 guides · 48 codes · 4 demo cases'),
        );
        expect(find.text('38 guides · 48 codes · 4 demo cases'), findsOneWidget);
        await scrollToAndEnsureVisible(tester, find.text('Seed sample log'));
        await tester.tap(find.text('Seed sample log'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Log tab (populated state)
        await tester.tap(find.text('Log'));
        await tester.pumpAndSettle();
        await scrollToAndEnsureVisible(
          tester,
          find.text('Ceiling fan spinning slowly with low hum'),
        );
        expect(
          find.text('Ceiling fan spinning slowly with low hum'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
