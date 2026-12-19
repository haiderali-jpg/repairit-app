import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairit/engine/engine.dart';
import 'package:repairit/ui/screens/photo_triage_screen.dart';

import 'test_helpers.dart';

void main() {
  for (final scale in <double>[1.0, 1.15]) {
    testWidgets(
      'PhotoTriageScreen handles demo E6, hard safety stop, and AI fallback at 360x800 (${scale}x)',
      (tester) async {
        configurePhoneViewport(tester);
        final harness = await TestHarness.create();

        await tester.pumpWidget(
          harness.buildScreen(
            PhotoTriageScreen(onOpenSettings: () {}),
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Trigger Demo Mode: Gree AC showing E6
        await tester.scrollUntilVisible(find.text('Gree AC showing E6'), 200);
        await tester.tap(find.text('Gree AC showing E6'));
        await tester.pumpAndSettle();
        expect(find.text('Open top match'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Trigger Demo Mode: Main DB breaker burnt smell -> Hard Safety Stop
        await tester.scrollUntilVisible(
          find.text('Main DB breaker burnt smell'),
          200,
        );
        await tester.tap(find.text('Main DB breaker burnt smell'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Stop — safety hazard detected'),
          200,
        );
        expect(find.text('Call Rescue 1122'), findsOneWidget);
        expect(find.text('Call Gas 1199 (SNGPL / SSGC)'), findsOneWidget);
        expect(find.text('Open top match'), findsNothing);
        expect(tester.takeException(), isNull);

        // Render unverified AI fallback suggestion
        const fallbackResult = TriageResult(
          matches: <TriageMatch>[],
          hardStopDanger: false,
          dangerTriggerReason: null,
          unverifiedFallbackSteps: <String>[
            'Unplug the appliance and check power cord.',
          ],
          aiSummary: 'Unknown espresso heater symptom.',
          isFromAi: true,
        );
        await tester.pumpWidget(
          harness.buildScreen(
            PhotoTriageScreen(
              onOpenSettings: () {},
              initialResult: fallbackResult,
            ),
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Unverified AI suggestion'),
          200,
        );
        expect(find.text('Unverified AI suggestion'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
