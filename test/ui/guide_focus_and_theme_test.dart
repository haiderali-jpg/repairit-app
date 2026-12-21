import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairit/ui/screens/guide_detail_screen.dart';

import 'test_helpers.dart';

void main() {
  for (final scale in <double>[1.0, 1.15]) {
    testWidgets(
      'GuideDetailScreen supports progressive disclosure and Hybrid Focus Mode at 360x800 (${scale}x)',
      (tester) async {
        configurePhoneViewport(tester);
        final harness = await TestHarness.create();
        final acGuide = harness.repairProvider.guideById(
          'ac_indoor_outdoor_comm',
        )!;
        final totalSteps = acGuide.repairSteps.length;
        final firstStep = acGuide.repairSteps.first;

        await tester.pumpWidget(
          harness.buildScreen(
            GuideDetailScreen(
              guide: acGuide,
              sourceLabel: 'Demo Mode',
            ),
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Demo Mode'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Expand progressive disclosure panels cleanly
        for (final header in <String>[
          'Tools needed',
          'Difficulty & time',
          'Why this happens',
        ]) {
          final finder = find.text(header);
          if (finder.evaluate().isNotEmpty) {
            await scrollToAndEnsureVisible(tester, finder);
            await tester.tap(finder);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }

        // Enter Hybrid Focus Mode by tapping the first step card
        final firstStepFinder = find.text('${firstStep.stepNumber}. ${firstStep.title}');
        await scrollToAndEnsureVisible(tester, firstStepFinder);
        await tester.tap(firstStepFinder);
        await tester.pumpAndSettle();

        expect(find.text('Step 1 of $totalSteps'), findsOneWidget);
        expect(find.text('Mark Done \u2192 Next Step'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Mark step 1 done and advance to step 2
        await tester.tap(find.text('Mark Done \u2192 Next Step'));
        await tester.pumpAndSettle();
        expect(find.text('Step 2 of $totalSteps'), findsOneWidget);

        // Return to Overview and verify completion counter updated
        await tester.tap(find.text('All steps'));
        await tester.pumpAndSettle();
        await scrollToAndEnsureVisible(tester, find.text('1/$totalSteps done'));
        expect(find.text('1/$totalSteps done'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'App renders cleanly in Dark Mode across all 4 tabs at 360x800 (1.15x)',
    (tester) async {
      configurePhoneViewport(tester);
      final harness = await TestHarness.create();
      await harness.settingsProvider.setThemeMode(ThemeMode.dark);

      await tester.pumpWidget(harness.buildApp(textScale: 1.15));
      await tester.pumpAndSettle();
      expect(find.text('Scan Broken Item'), findsOneWidget);
      expect(find.text('Start photo triage'), findsOneWidget);
      expect(tester.takeException(), isNull);

      for (final tab in <String>['Codes', 'Log', 'Settings', 'Diagnose']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );
}
