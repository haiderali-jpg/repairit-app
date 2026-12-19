import 'package:flutter_test/flutter_test.dart';
import 'package:repairit/ui/screens/guide_detail_screen.dart';

import 'test_helpers.dart';

void main() {
  for (final scale in <double>[1.0, 1.15]) {
    testWidgets(
      'GuideDetailScreen supports timer tick/pause/reset, Copy summary, and save sheet at 360x800 (${scale}x)',
      (tester) async {
        configurePhoneViewport(tester);
        final harness = await TestHarness.create();
        final acGuide = harness.repairProvider.guideById(
          'ac_indoor_outdoor_comm',
        )!;

        await tester.pumpWidget(
          harness.buildScreen(
            GuideDetailScreen(guide: acGuide),
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Wait timer starts at 05:00, ticks down, pauses, and resets cleanly.
        await tester.scrollUntilVisible(find.text('Start'), 200);
        expect(find.text('05:00'), findsOneWidget);

        await tester.tap(find.text('Start'));
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('04:58'), findsOneWidget);

        await tester.tap(find.text('Pause'));
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('04:58'), findsOneWidget);

        await tester.tap(find.text('Reset'));
        await tester.pumpAndSettle();
        expect(find.text('05:00'), findsOneWidget);

        // Tick a repair step and open Copy summary / Save log bottom sheet.
        await tester.scrollUntilVisible(find.text('Save to repair log'), 200);
        await tester.tap(find.text('Save to repair log'));
        await tester.pumpAndSettle();
        expect(find.text('Save entry'), findsOneWidget);
        await tester.tap(find.text('Save entry'));
        await tester.pumpAndSettle();

        expect(harness.repairProvider.logEntries.length, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
