import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairit/ui/screens/auth_screen.dart';
import 'package:repairit/ui/theme/app_icons.dart';
import 'package:repairit/ui/theme/app_theme.dart';
import 'package:repairit/ui/widgets/motion_primitives.dart';
import 'package:repairit/ui/widgets/repairit_logo.dart';

import 'test_helpers.dart';

void main() {
  for (final scale in <double>[1.0, 1.15]) {
    testWidgets(
      'AuthScreen supports Email validation, Create Account, Google sign-in, and Sign out at 360x800 (${scale}x)',
      (tester) async {
        configurePhoneViewport(tester);
        final harness = await TestHarness.create();

        await tester.pumpWidget(harness.buildApp(textScale: scale));
        await tester.pumpAndSettle();

        // Open AuthScreen from the Home header Sign in pill
        expect(find.byType(RepairItLogo), findsOneWidget);
        await tester.tap(find.text('Sign in').first);
        await tester.pumpAndSettle();

        expect(find.text('Welcome back'), findsOneWidget);
        expect(find.text('Continue offline'), findsOneWidget);
        expect(find.text('Continue with Google'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Invalid email validation
        final fields = find.descendant(
          of: find.byType(AuthScreen),
          matching: find.byType(TextField),
        );
        final signInSubmit = find.descendant(
          of: find.byType(AuthScreen),
          matching: find.text('Sign in'),
        ).last;

        await tester.enterText(fields.at(0), 'not-an-email');
        await tester.enterText(fields.at(1), 'secret1');
        await tester.ensureVisible(signInSubmit);
        await tester.pumpAndSettle();
        await tester.tap(signInSubmit);
        await tester.pumpAndSettle();
        expect(find.text('Enter a valid email address.'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Short password validation
        await tester.enterText(fields.at(0), 'sara@example.com');
        await tester.enterText(fields.at(1), '123');
        await tester.ensureVisible(signInSubmit);
        await tester.pumpAndSettle();
        await tester.tap(signInSubmit);
        await tester.pumpAndSettle();
        expect(
          find.text('Password must be at least 6 characters.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Switch to Create account & toggle password visibility blur-crossfade
        final createTab = find.descendant(
          of: find.byType(AuthScreen),
          matching: find.text('Create account'),
        ).first;
        await tester.ensureVisible(createTab);
        await tester.pumpAndSettle();
        await tester.tap(createTab);
        await tester.pumpAndSettle();
        expect(find.text('Full name (optional)'), findsOneWidget);

        final showPassword = find.byTooltip('Show password');
        await tester.ensureVisible(showPassword);
        await tester.pumpAndSettle();
        await tester.tap(showPassword);
        await tester.pumpAndSettle();
        expect(find.byTooltip('Hide password'), findsOneWidget);

        final createFields = find.descendant(
          of: find.byType(AuthScreen),
          matching: find.byType(TextField),
        );
        await tester.enterText(createFields.at(0), 'Sara Tariq');
        await tester.enterText(createFields.at(1), 'sara@example.com');
        await tester.enterText(createFields.at(2), 'repair2026');
        final createSubmit = find.descendant(
          of: find.byType(AuthScreen),
          matching: find.text('Create account'),
        ).last;
        await tester.ensureVisible(createSubmit);
        await tester.pumpAndSettle();
        await tester.tap(createSubmit);
        await tester.pumpAndSettle();

        // Returned to HomeShell signed in
        expect(harness.authProvider.isSignedIn, isTrue);
        expect(harness.authProvider.currentUser?.displayName, 'Sara Tariq');
        expect(find.text('Sara'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Navigate to Settings and verify Email badge + Sign out
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(find.text('Sara Tariq'), findsOneWidget);
        expect(find.text('Email'), findsOneWidget);

        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();
        expect(harness.authProvider.isSignedIn, isFalse);
        expect(find.text('Sign in with Email or Google'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Open AuthScreen from Settings Account card & test Continue with Google
        await tester.tap(find.text('Sign in').hitTestable());
        await tester.pumpAndSettle();
        final googleButton = find.text('Continue with Google');
        await scrollToAndEnsureVisible(tester, googleButton);
        await tester.ensureVisible(googleButton);
        await tester.pumpAndSettle();
        await tester.tap(googleButton);
        await tester.pumpAndSettle();

        expect(find.text('Choose a Google account'), findsOneWidget);
        expect(find.text('Local preview'), findsOneWidget);
        final aminaChoice = find.text('Amina Khan');
        await tester.ensureVisible(aminaChoice);
        await tester.pumpAndSettle();
        await tester.tap(aminaChoice);
        await tester.pumpAndSettle();

        expect(harness.authProvider.isSignedIn, isTrue);
        expect(harness.authProvider.currentUser?.displayName, 'Amina Khan');
        expect(find.text('Google (Local preview)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final brightness in <Brightness>[Brightness.light, Brightness.dark]) {
    testWidgets(
      'Motion primitives and RepairItLogo settle cleanly in ${brightness.name} mode',
      (tester) async {
        configurePhoneViewport(tester);
        var switchValue = false;
        var iconToggled = false;
        var pulseTick = 0;
        var expanded = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: brightness == Brightness.dark
                ? AppTheme.dark(useGoogleFonts: false)
                : AppTheme.light(useGoogleFonts: false),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: <Widget>[
                      StaggeredListItem(
                        index: 0,
                        child: SuccessPulse(
                          trigger: pulseTick,
                          child: const RepairItLogo(size: 48),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SquashSwitch(
                        value: switchValue,
                        semanticLabel: 'Test toggle',
                        onChanged: (next) =>
                            setState(() => switchValue = next),
                      ),
                      const SizedBox(height: 16),
                      IconButton(
                        tooltip: 'Swap icon',
                        onPressed: () {
                          setState(() {
                            iconToggled = !iconToggled;
                            pulseTick++;
                            expanded = !expanded;
                          });
                        },
                        icon: BlurCrossfadeIcon(
                          icon: iconToggled ? AppIcons.check : AppIcons.copy,
                          iconKey: iconToggled,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const MaskReveal(
                        child: FollowThroughBlock(
                          delay: Duration(milliseconds: 60),
                          child: Text('Revealed content'),
                        ),
                      ),
                      SnappyDisclosure(
                        expanded: expanded,
                        child: const Text('Expanded panel text'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.byType(RepairItLogo), findsOneWidget);
        expect(find.text('Revealed content'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byType(SquashSwitch));
        await tester.pumpAndSettle();
        expect(switchValue, isTrue);

        await tester.tap(find.byTooltip('Swap icon'));
        await tester.pumpAndSettle();
        expect(find.text('Expanded panel text'), findsOneWidget);
        expect(pulseTick, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'HomeShell preserves Diagnose scroll position across tab switches',
    (tester) async {
      configurePhoneViewport(tester);
      final harness = await TestHarness.create();

      await tester.pumpWidget(harness.buildApp(textScale: 1.0));
      await tester.pumpAndSettle();

      final diagnoseList = find.byKey(
        const PageStorageKey<String>('diagnose_tab_scroll'),
      );
      await tester.drag(diagnoseList, const Offset(0, -350));
      await tester.pumpAndSettle();

      final scrollableState = tester.state<ScrollableState>(
        find
            .descendant(
              of: diagnoseList,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final offsetBefore = scrollableState.position.pixels;
      expect(offsetBefore, greaterThan(100));

      await tester.tap(find.text('Codes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diagnose'));
      await tester.pumpAndSettle();

      final offsetAfter = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: diagnoseList,
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position
          .pixels;
      expect(offsetAfter, closeTo(offsetBefore, 1.0));
      expect(tester.takeException(), isNull);
    },
  );
}
