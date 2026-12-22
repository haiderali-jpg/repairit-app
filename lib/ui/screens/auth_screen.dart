import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../state/auth_provider.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import '../widgets/app_routes.dart';
import '../widgets/kinetic_button.dart';
import '../widgets/ledger_card.dart';
import '../widgets/motion_primitives.dart';
import '../widgets/repairit_logo.dart';
import '../widgets/repairit_toast.dart';
import '../widgets/sheet_drag_handle.dart';
import '../widgets/status_badge.dart';

/// Calm two-path Material 3 authentication screen supporting:
/// 1. Email & Password (Sign In / Create Account) with local persistence.
/// 2. Continue with Google (routed through [AuthRepository.signInWithGoogle]
///    with a local preview account picker until Firebase OAuth is linked).
///
/// Always non-blocking: users can tap `"Continue offline"` or close at any
/// time to return straight to offline manuals and emergency tools.
class AuthScreen extends StatefulWidget {
  /// Creates the authentication screen.
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isCreateAccount = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  bool _googleSheetOpen = false;
  bool _shouldPopAfterPulse = false;
  int _successPulseTick = 0;
  String? _inlineError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _setMode(bool createAccount) {
    if (_isCreateAccount == createAccount) return;
    unawaited(HapticFeedback.selectionClick());
    context.read<AuthProvider>().clearError();
    setState(() {
      _isCreateAccount = createAccount;
      _inlineError = null;
    });
  }

  Future<void> _submitEmailAuth() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final name = _nameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (!LocalAuthRepository.isValidEmail(email)) {
      setState(() => _inlineError = 'Enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(
        () => _inlineError = 'Password must be at least 6 characters.',
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _inlineError = null;
    });

    final auth = context.read<AuthProvider>();
    final result = _isCreateAccount
        ? await auth.createAccountWithEmail(
            name: name,
            email: email,
            password: password,
          )
        : await auth.signInWithEmail(
            email: email,
            password: password,
          );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result.isSuccess && result.user != null) {
      _onAuthSuccess(result.user!);
    } else {
      setState(() {
        _inlineError = result.errorMessage ?? 'Unable to sign in right now.';
      });
    }
  }

  Future<void> _openGooglePicker() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _googleSheetOpen = true;
      _inlineError = null;
    });

    final selected = await showRepairItBottomSheet<_GoogleAccountChoice>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _GoogleAccountPickerSheet(),
    );

    if (!mounted) return;
    setState(() => _googleSheetOpen = false);

    if (selected == null) return;

    setState(() => _isSubmitting = true);
    final auth = context.read<AuthProvider>();
    final result = await auth.signInWithGoogle(
      email: selected.email,
      displayName: selected.displayName,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result.isSuccess && result.user != null) {
      _onAuthSuccess(result.user!);
    } else {
      setState(() {
        _inlineError =
            result.errorMessage ?? 'Could not complete Google sign in.';
      });
    }
  }

  void _onAuthSuccess(AuthUser user) {
    unawaited(HapticFeedback.mediumImpact());
    showRepairItToast(
      context,
      'Signed in as ${user.displayName}.',
      icon: AppIcons.check,
    );
    _shouldPopAfterPulse = true;
    setState(() => _successPulseTick++);
  }

  void _handleSuccessPulseDone() {
    if (!_shouldPopAfterPulse || !mounted) return;
    _shouldPopAfterPulse = false;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTapTarget,
            minHeight: AppSpacing.minTapTarget,
          ),
          tooltip: 'Close',
          onPressed: () => Navigator.of(context).pop(false),
          icon: const Icon(AppIcons.close, size: AppIcons.size),
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(
                'Continue offline',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
      body: StageFocusContainer(
        recessed: _googleSheetOpen,
        child: SafeArea(
          top: false,
          child: ListView(
            key: const PageStorageKey<String>('auth_screen_scroll'),
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            children: <Widget>[
              // Brand emblem with finite SuccessPulse on sign-in
              Center(
                child: SuccessPulse(
                  trigger: _successPulseTick,
                  haloColor: t.accent,
                  haloPadding: 14.0,
                  onComplete: _handleSuccessPulseDone,
                  child: const RepairItLogo(size: 56),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _isCreateAccount ? 'Create account' : 'Welcome back',
                textAlign: TextAlign.center,
                style: text.screenDisplay,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Sync your profile locally. Offline manuals always stay unlocked.',
                textAlign: TextAlign.center,
                style: text.bodyCompact,
              ),
              const SizedBox(height: AppSpacing.lg),
              LedgerCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Animated pill switcher (Sign in / Create account)
                    FollowThroughBlock(
                      delay: const Duration(milliseconds: 60),
                      child: _AuthModeSwitcher(
                        isCreateAccount: _isCreateAccount,
                        onChanged: _setMode,
                      ),
                    ),
                    if (_isSubmitting) ...<Widget>[
                      const SizedBox(height: AppSpacing.md),
                      InlineProgressBar(
                        progress: 0.72,
                        color: t.accent,
                        height: 4.0,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    // Email & Password fields with Follow-Through settle
                    FollowThroughBlock(
                      delay: const Duration(milliseconds: 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          SnappyDisclosure(
                            expanded: _isCreateAccount,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.md,
                              ),
                              child: TextField(
                                controller: _nameController,
                                textInputAction: TextInputAction.next,
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                  hintText: 'Full name (optional)',
                                  prefixIcon: Icon(
                                    AppIcons.user,
                                    size: AppIcons.size,
                                    color: t.accent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) {
                              if (_inlineError != null) {
                                setState(() => _inlineError = null);
                              }
                            },
                            decoration: InputDecoration(
                              hintText: 'Email address',
                              prefixIcon: Icon(
                                AppIcons.mail,
                                size: AppIcons.size,
                                color: t.accent,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            enableSuggestions: false,
                            autocorrect: false,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => unawaited(_submitEmailAuth()),
                            onChanged: (_) {
                              if (_inlineError != null) {
                                setState(() => _inlineError = null);
                              }
                            },
                            decoration: InputDecoration(
                              hintText: 'Password (min 6 characters)',
                              prefixIcon: Icon(
                                AppIcons.lock,
                                size: AppIcons.size,
                                color: t.accent,
                              ),
                              suffixIcon: IconButton(
                                constraints: const BoxConstraints(
                                  minWidth: AppSpacing.minTapTarget,
                                  minHeight: AppSpacing.minTapTarget,
                                ),
                                tooltip: _obscurePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                onPressed: () {
                                  unawaited(HapticFeedback.selectionClick());
                                  setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  );
                                },
                                icon: BlurCrossfadeIcon(
                                  icon: _obscurePassword
                                      ? AppIcons.eye
                                      : AppIcons.eyeOff,
                                  iconKey: _obscurePassword,
                                  size: AppIcons.size,
                                  color: t.inkMuted,
                                ),
                              ),
                            ),
                          ),
                          if (_inlineError != null) ...<Widget>[
                            const SizedBox(height: AppSpacing.md),
                            MaskReveal(
                              key: ValueKey<String>(_inlineError!),
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: t.dangerWash,
                                  borderRadius:
                                      BorderRadius.circular(t.radiusControl),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Icon(
                                      AppIcons.danger,
                                      size: 16,
                                      color: t.onDangerWash,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        _inlineError!,
                                        style: text.labelBold.copyWith(
                                          color: t.onDangerWash,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    // Primary Email CTA & Google path
                    FollowThroughBlock(
                      delay: const Duration(milliseconds: 180),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          KineticButton(
                            label: _isCreateAccount
                                ? 'Create account'
                                : 'Sign in',
                            variant: KineticButtonVariant.primary,
                            onPressed:
                                _isSubmitting ? null : () => unawaited(_submitEmailAuth()),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: <Widget>[
                              Expanded(child: Divider(color: t.hairline)),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                ),
                                child: Text(
                                  'or',
                                  style: text.label.copyWith(color: t.inkMuted),
                                ),
                              ),
                              Expanded(child: Divider(color: t.hairline)),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _GoogleSignInButton(
                            enabled: !_isSubmitting,
                            onPressed: () => unawaited(_openGooglePicker()),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Stored locally on this device until Firebase OAuth is linked.',
                textAlign: TextAlign.center,
                style: text.label.copyWith(color: t.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthModeSwitcher extends StatelessWidget {
  const _AuthModeSwitcher({
    required this.isCreateAccount,
    required this.onChanged,
  });

  final bool isCreateAccount;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final duration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 200),
    );

    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.surfaceRecessed,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Stack(
        children: <Widget>[
          AnimatedAlign(
            duration: duration,
            curve: Curves.easeOutCubic,
            alignment: isCreateAccount
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: t.ambientShadow,
                ),
              ),
            ),
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => onChanged(false),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          'Sign in',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyCompactBold.copyWith(
                            color: isCreateAccount
                                ? t.inkSecondary
                                : t.inkPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => onChanged(true),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          'Create account',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyCompactBold.copyWith(
                            color: isCreateAccount
                                ? t.inkPrimary
                                : t.inkSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoogleSignInButton extends StatelessWidget {
  const _GoogleSignInButton({
    required this.enabled,
    required this.onPressed,
  });

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;

    return OutlinedButton(
      onPressed: enabled ? onPressed : null,
      style: OutlinedButton.styleFrom(
        backgroundColor: t.surface,
        foregroundColor: t.inkPrimary,
        side: BorderSide(color: t.borderInteractive, width: 1.0),
        shape: const StadiumBorder(),
        minimumSize: const Size(double.infinity, AppSpacing.buttonHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          _GoogleGMark(
            size: 18,
            color: enabled ? t.inkPrimary : t.inkMuted,
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              'Continue with Google',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyCompactBold.copyWith(
                color: enabled ? t.inkPrimary : t.inkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Minimalist monochrome vector `"G"` mark drawn with zero external assets.
class _GoogleGMark extends StatelessWidget {
  const _GoogleGMark({
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _GoogleGMarkPainter(color: color),
      ),
    );
  }
}

class _GoogleGMarkPainter extends CustomPainter {
  const _GoogleGMarkPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final strokeW = s * 0.19;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (s - strokeW) / 2;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    // Clean open circular C-arc (~290 degrees)
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi * 0.22,
      math.pi * 1.56,
      false,
      paint,
    );

    // Horizontal crossbar completing the geometric "G"
    canvas.drawLine(
      Offset(center.dx + s * 0.04, center.dy + s * 0.01),
      Offset(center.dx + radius, center.dy + s * 0.01),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _GoogleGMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _GoogleAccountChoice {
  const _GoogleAccountChoice({
    required this.displayName,
    required this.email,
  });

  final String displayName;
  final String email;
}

class _GoogleAccountPickerSheet extends StatefulWidget {
  const _GoogleAccountPickerSheet();

  @override
  State<_GoogleAccountPickerSheet> createState() =>
      _GoogleAccountPickerSheetState();
}

class _GoogleAccountPickerSheetState extends State<_GoogleAccountPickerSheet> {
  static const List<_GoogleAccountChoice> _presetAccounts =
      <_GoogleAccountChoice>[
    _GoogleAccountChoice(
      displayName: 'Amina Khan',
      email: 'amina.khan@gmail.com',
    ),
    _GoogleAccountChoice(
      displayName: 'Bilal Ahmed',
      email: 'bilal.ahmed@gmail.com',
    ),
  ];

  final TextEditingController _customEmailController = TextEditingController();
  String? _sheetError;

  @override
  void dispose() {
    _customEmailController.dispose();
    super.dispose();
  }

  void _selectCustomEmail() {
    final email = _customEmailController.text.trim().toLowerCase();
    if (!LocalAuthRepository.isValidEmail(email)) {
      setState(() => _sheetError = 'Enter a valid Google email address.');
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    Navigator.of(context).pop(
      _GoogleAccountChoice(
        displayName: LocalAuthRepository.displayNameFromEmail(email),
        email: email,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg + bottomInset,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SheetDragHandle(),
              FollowThroughBlock(
                delay: const Duration(milliseconds: 50),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        _GoogleGMark(size: 20, color: t.inkPrimary),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Choose a Google account',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.screenTitle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        StatusBadge.source('Local preview'),
                        Text(
                          'Binds locally until Firebase OAuth is linked.',
                          style: text.label.copyWith(color: t.inkSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              FollowThroughBlock(
                delay: const Duration(milliseconds: 110),
                child: LedgerCard(
                  padding: EdgeInsets.zero,
                  tonal: true,
                  borderRadius: 18.0,
                  child: Column(
                    children: List<Widget>.generate(
                      _presetAccounts.length,
                      (index) {
                        final account = _presetAccounts[index];
                        final initials = account.displayName
                            .split(' ')
                            .where((p) => p.isNotEmpty)
                            .take(2)
                            .map((p) => p[0].toUpperCase())
                            .join();
                        return Column(
                          children: <Widget>[
                            if (index > 0)
                              Divider(height: 1.0, color: t.hairline),
                            InkWell(
                              onTap: () {
                                unawaited(HapticFeedback.selectionClick());
                                Navigator.of(context).pop(account);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.md,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: t.accentWash,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: Text(
                                          initials,
                                          style: text.labelBold.copyWith(
                                            color: t.onAccentWash,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            account.displayName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: text.bodyCompactBold,
                                          ),
                                          Text(
                                            account.email,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: text.label,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      AppIcons.chevronRight,
                                      size: 18,
                                      color: t.inkMuted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              FollowThroughBlock(
                delay: const Duration(milliseconds: 170),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TextField(
                      controller: _customEmailController,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      onChanged: (_) {
                        if (_sheetError != null) {
                          setState(() => _sheetError = null);
                        }
                      },
                      onSubmitted: (_) => _selectCustomEmail(),
                      decoration: InputDecoration(
                        hintText: 'Use another Google email',
                        prefixIcon: Icon(
                          AppIcons.mail,
                          size: AppIcons.size,
                          color: t.accent,
                        ),
                      ),
                    ),
                    if (_sheetError != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _sheetError!,
                        style: text.labelBold.copyWith(color: t.danger),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    KineticButton(
                      label: 'Continue',
                      variant: KineticButtonVariant.primary,
                      onPressed: _selectCustomEmail,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
