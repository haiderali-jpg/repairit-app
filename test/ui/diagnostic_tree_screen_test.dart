import 'package:flutter_test/flutter_test.dart';
import 'package:repairit/ui/screens/diagnostic_tree_screen.dart';

import 'test_helpers.dart';

void main() {
  for (final scale in <double>[1.0, 1.15]) {
    testWidgets(
      'DiagnosticTreeScreen shows Not sure hint and enforces hard safety stop at 360x800 (${scale}x)',
      (tester) async {
        configurePhoneViewport(tester);
        final harness = await TestHarness.create();
        final breakerGuide = harness.repairProvider.guideById(
          'breaker_tripping_repeatedly',
        )!;

        await tester.pumpWidget(
          harness.buildScreen(
            DiagnosticTreeScreen(guide: breakerGuide),
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Tapping "Not sure" reveals visual check hint and routes to danger stop.
        await tester.tap(find.text('Not sure'));
        await tester.pumpAndSettle();

        expect(find.text('Stop — safety hazard detected'), findsOneWidget);
        expect(find.text('View repair steps'), findsNothing);
        expect(find.text('Call Rescue 1122'), findsOneWidget);
        expect(find.text('Call Gas 1199 (SNGPL / SSGC)'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Tap-to-call buttons invoke EmergencyCallService with 1122 & 1199.
        await tester.scrollUntilVisible(find.text('Call Rescue 1122'), 200);
        await tester.tap(find.text('Call Rescue 1122'));
        await tester.pumpAndSettle();
        expect(harness.calledNumbers, contains('1122'));
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Call Gas 1199 (SNGPL / SSGC)'),
          200,
        );
        await tester.tap(find.text('Call Gas 1199 (SNGPL / SSGC)'));
        await tester.pumpAndSettle();
        expect(harness.calledNumbers, contains('1199'));
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        // Back button returns safely to the first question.
        await tester.scrollUntilVisible(find.text('Back'), 200);
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        expect(find.text('Yes'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
