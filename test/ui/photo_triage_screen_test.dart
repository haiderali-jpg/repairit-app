import 'package:flutter/foundation.dart' show ValueKey;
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
        final greeScenario = find.text('Gree AC showing E6');
        await scrollToAndEnsureVisible(tester, greeScenario);
        await tester.tap(greeScenario);
        await tester.pumpAndSettle();
        await scrollToAndEnsureVisible(
          tester,
          find.text('Open top match'),
          delta: -200,
        );
        expect(find.text('Open top match'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Trigger Demo Mode: Main DB breaker burnt smell -> Hard Safety Stop
        final breakerScenario = find.text('Main DB breaker burnt smell');
        await scrollToAndEnsureVisible(tester, breakerScenario);
        await tester.ensureVisible(breakerScenario);
        await tester.pumpAndSettle();
        await tester.tap(breakerScenario);
        await tester.pumpAndSettle();
        await scrollToAndEnsureVisible(
          tester,
          find.text('Stop — safety hazard detected'),
        );
        expect(find.text('Stop — safety hazard detected'), findsOneWidget);
        await scrollToAndEnsureVisible(tester, find.text('Call Rescue 1122'));
        expect(find.text('Call Rescue 1122'), findsOneWidget);
        await scrollToAndEnsureVisible(
          tester,
          find.text('Call Gas 1199 (SNGPL / SSGC)'),
        );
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
              key: const ValueKey<String>('fallback'),
              onOpenSettings: () {},
              initialResult: fallbackResult,
            ),
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        await scrollToAndEnsureVisible(
          tester,
          find.text('Unverified AI suggestion'),
        );
        expect(find.text('Unverified AI suggestion'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
