import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairit/services/services.dart';
import 'package:repairit/state/auth_provider.dart';
import 'package:repairit/ui/screens/auth_screen.dart';
import 'package:repairit/ui/screens/home_shell.dart';
import 'package:repairit/ui/theme/app_icons.dart';
import 'package:repairit/ui/theme/app_theme.dart';
import 'package:repairit/ui/widgets/motion_primitives.dart';
import 'package:repairit/ui/widgets/repairit_logo.dart';

import 'test_helpers.dart';

/// Deterministic in-memory [AuthRepository] simulating Firebase + native Google
/// Sign-In without requiring live Firebase initialization on CI.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.initialUser}) : _activeUser = initialUser;

  final AuthUser? initialUser;
  final Map<String, ({String name, String password})> _accounts =
      <String, ({String name, String password})>{};
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();

  AuthUser? _activeUser;
  int resetEmailCount = 0;
  int googleSignInCount = 0;
  String? lastResetEmail;

  @override
  bool get usesNativeGoogleSignIn => true;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  @override
  Future<AuthUser?> loadActiveSession() async => _activeUser;

  void emitExternalUser(AuthUser? user) {
    _activeUser = user;
    _controller.add(user);
  }

  Future<void> dispose() => _controller.close();

  @override
  Future<AuthResult> createAccountWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (!LocalAuthRepository.isValidEmail(normalized)) {
      return const AuthResult.failure('Enter a valid email address.');
    }
    if (password.length < 6) {
      return const AuthResult.failure(
        'Password must be at least 6 characters.',
      );
    }
    if (_accounts.containsKey(normalized)) {
      return const AuthResult.failure(
        'An account with this email already exists. Try signing in.',
      );
    }
    final resolvedName = name.trim().isNotEmpty
        ? name.trim()
        : LocalAuthRepository.displayNameFromEmail(normalized);
    _accounts[normalized] = (name: resolvedName, password: password);
    final user = AuthUser(
      id: 'uid_$normalized',
      email: normalized,
      displayName: resolvedName,
      method: AuthSignInMethod.emailPassword,
      signedInAt: DateTime(2026, 12, 22),
    );
    _activeUser = user;
    _controller.add(user);
    return AuthResult.success(user);
  }

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    final record = _accounts[normalized];
    if (record == null || record.password != password) {
      return const AuthResult.failure(
        'Incorrect email or password. Please check and try again.',
      );
    }
    final user = AuthUser(
      id: 'uid_$normalized',
      email: normalized,
      displayName: record.name,
      method: AuthSignInMethod.emailPassword,
      signedInAt: DateTime(2026, 12, 22),
    );
    _activeUser = user;
    _controller.add(user);
    return AuthResult.success(user);
  }

  @override
  Future<AuthActionResult> sendPasswordResetEmail({
    required String email,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (!LocalAuthRepository.isValidEmail(normalized)) {
      return const AuthActionResult.failure('Enter a valid email address.');
    }
    resetEmailCount++;
    lastResetEmail = normalized;
    return AuthActionResult.success(
      'Password reset link sent to $normalized. Check your inbox.',
    );
  }

  @override
  Future<AuthResult> signInWithGoogle({
    String? email,
    String? displayName,
  }) async {
    googleSignInCount++;
    final user = AuthUser(
      id: 'google_uid_amina',
      email: (email ?? 'amina.khan@gmail.com').trim().toLowerCase(),
      displayName: (displayName ?? 'Amina Khan').trim(),
      method: AuthSignInMethod.google,
      signedInAt: DateTime(2026, 12, 22),
    );
    _activeUser = user;
    _controller.add(user);
    return AuthResult.success(user);
  }

  @override
  Future<void> signOut() async {
    _activeUser = null;
    _controller.add(null);
  }
}

void main() {
  group('AuthProvider & FirebaseAuthRepository safety', () {
    test('FirebaseAuthRepository instantiates safely without live Firebase', () {
      expect(FirebaseAuthRepository.new, returnsNormally);
    });

    test('AuthProvider handles email signup, signout, reset, google, and stream',
        () async {
      final repo = FakeAuthRepository();
      addTearDown(repo.dispose);
      final provider = AuthProvider(repository: repo);
      addTearDown(provider.dispose);

      await provider.load();
      expect(provider.isSignedIn, isFalse);
      expect(provider.usesNativeGoogleSignIn, isTrue);

      final created = await provider.createAccountWithEmail(
        name: 'Zara Ali',
        email: 'zara@example.com',
        password: 'password123',
      );
      expect(created.isSuccess, isTrue);
      expect(provider.isSignedIn, isTrue);
      expect(provider.currentUser?.displayName, 'Zara Ali');

      final duplicate = await provider.createAccountWithEmail(
        name: 'Zara Ali',
        email: 'zara@example.com',
        password: 'password123',
      );
      expect(duplicate.isSuccess, isFalse);
      expect(provider.errorMessage, isNotNull);

      final reset = await provider.sendPasswordResetEmail(
        email: 'zara@example.com',
      );
      expect(reset.isSuccess, isTrue);
      expect(repo.resetEmailCount, 1);
      expect(repo.lastResetEmail, 'zara@example.com');

      await provider.signOut();
      expect(provider.isSignedIn, isFalse);

      final badLogin = await provider.signInWithEmail(
        email: 'zara@example.com',
        password: 'wrongpassword',
      );
      expect(badLogin.isSuccess, isFalse);

      final goodLogin = await provider.signInWithEmail(
        email: 'zara@example.com',
        password: 'password123',
      );
      expect(goodLogin.isSuccess, isTrue);
      expect(provider.isSignedIn, isTrue);

      await provider.signOut();
      final google = await provider.signInWithGoogle();
      expect(google.isSuccess, isTrue);
      expect(provider.currentUser?.method, AuthSignInMethod.google);
      expect(repo.googleSignInCount, 1);

      repo.emitExternalUser(null);
      await Future<void>.delayed(Duration.zero);
      expect(provider.isSignedIn, isFalse);
    });
  });

  for (final scale in <double>[1.0, 1.15]) {
    testWidgets(
      'Gatekeeper AuthScreen handles validation, reset, signup, Google, and sign-out at 360x800 (${scale}x)',
      (tester) async {
        configurePhoneViewport(tester);
        final fakeRepo = FakeAuthRepository();
        addTearDown(fakeRepo.dispose);
        final harness = await TestHarness.create(authRepository: fakeRepo);

        await tester.pumpWidget(
          harness.buildApp(
            textScale: scale,
            requireAuthGate: true,
          ),
        );
        await tester.pumpAndSettle();

        // Unauthenticated users land on gatekeeper AuthScreen (no HomeShell)
        expect(find.byType(AuthScreen), findsOneWidget);
        expect(find.byType(HomeShell), findsNothing);
        expect(find.byType(RepairItLogo), findsOneWidget);
        expect(find.text('Continue offline'), findsNothing);
        expect(find.text('Welcome back'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Invalid email validation + shake
        final fields = find.descendant(
          of: find.byType(AuthScreen),
          matching: find.byType(TextField),
        );
        final signInSubmit = find
            .descendant(
              of: find.byType(AuthScreen),
              matching: find.text('Sign in'),
            )
            .last;

        await tester.enterText(fields.at(0), 'not-an-email');
        await tester.enterText(fields.at(1), 'secret1');
        await tester.ensureVisible(signInSubmit);
        await tester.pumpAndSettle();
        await tester.tap(signInSubmit);
        await tester.pumpAndSettle();
        expect(find.text('Enter a valid email address.'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Short password validation + shake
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

        // Password reset flow
        final forgotBtn = find.text('Forgot password?');
        await tester.ensureVisible(forgotBtn);
        await tester.pumpAndSettle();
        await tester.tap(forgotBtn);
        await tester.pumpAndSettle();
        expect(find.text('Reset password'), findsOneWidget);
        await tester.tap(find.text('Send reset link'));
        await tester.pumpAndSettle();
        expect(fakeRepo.resetEmailCount, 1);
        expect(fakeRepo.lastResetEmail, 'sara@example.com');
        expect(tester.takeException(), isNull);

        // Switch to Create account & toggle password visibility blur-crossfade
        final createTab = find
            .descendant(
              of: find.byType(AuthScreen),
              matching: find.text('Create account'),
            )
            .first;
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
        final createSubmit = find
            .descendant(
              of: find.byType(AuthScreen),
              matching: find.text('Create account'),
            )
            .last;
        await tester.ensureVisible(createSubmit);
        await tester.pumpAndSettle();
        await tester.tap(createSubmit);
        await tester.pumpAndSettle();

        // Gatekeeper transitions smoothly to HomeShell
        expect(harness.authProvider.isSignedIn, isTrue);
        expect(find.byType(HomeShell), findsOneWidget);
        expect(find.text('Sara'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Sign out via Settings Account card -> returns to AuthScreen gatekeeper
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(find.text('Sara Tariq'), findsOneWidget);
        expect(find.text('Email'), findsOneWidget);
        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();
        expect(harness.authProvider.isSignedIn, isFalse);
        expect(find.byType(AuthScreen), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Continue with native Google Sign-In -> enters HomeShell
        final googleButton = find.text('Continue with Google');
        await scrollToAndEnsureVisible(tester, googleButton);
        await tester.ensureVisible(googleButton);
        await tester.pumpAndSettle();
        await tester.tap(googleButton);
        await tester.pumpAndSettle();
        expect(fakeRepo.googleSignInCount, 1);
        expect(harness.authProvider.isSignedIn, isTrue);
        expect(find.byType(HomeShell), findsOneWidget);
        expect(find.text('Amina'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Sign out via Home header avatar pill Account sheet -> back to AuthScreen
        await tester.tap(find.text('Amina'));
        await tester.pumpAndSettle();
        expect(find.text('Google'), findsOneWidget);
        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();
        expect(harness.authProvider.isSignedIn, isFalse);
        expect(find.byType(AuthScreen), findsOneWidget);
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
        var shakeTick = 0;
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
                        child: ShakeFeedback(
                          trigger: shakeTick,
                          child: SuccessPulse(
                            trigger: pulseTick,
                            child: const RepairItLogo(size: 48),
                          ),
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
                            shakeTick++;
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
        expect(shakeTick, 1);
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
