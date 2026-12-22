import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/auth_repository.dart';

export '../services/auth_repository.dart';

/// Manages RepairIt's gatekeeper authentication state.
///
/// Backed by any [AuthRepository] implementation (production uses
/// `FirebaseAuthRepository`; tests inject a fake or [LocalAuthRepository] so
/// widget tests never require live Firebase initialization).
class AuthProvider extends ChangeNotifier {
  /// Creates an auth state controller backed by [repository].
  AuthProvider({AuthRepository? repository})
      : _repository = repository ?? LocalAuthRepository();

  final AuthRepository _repository;

  StreamSubscription<AuthUser?>? _authSub;
  AuthUser? _currentUser;
  bool _isBusy = false;
  String? _errorMessage;

  /// Active signed-in user profile, or null when unauthenticated.
  AuthUser? get currentUser => _currentUser;

  /// True when an account session is active.
  bool get isSignedIn => _currentUser != null;

  /// True while an auth operation is running.
  bool get isBusy => _isBusy;

  /// True when Google Sign-In launches the native OAuth provider directly.
  bool get usesNativeGoogleSignIn => _repository.usesNativeGoogleSignIn;

  /// Latest inline validation or auth error message, if any.
  String? get errorMessage => _errorMessage;

  /// Restores the active session and subscribes to live auth state updates.
  Future<void> load() async {
    await _authSub?.cancel();
    _currentUser = await _repository.loadActiveSession();
    _errorMessage = null;
    _authSub = _repository.authStateChanges.listen((user) {
      if (_currentUser?.id == user?.id && _currentUser?.email == user?.email) {
        return;
      }
      _currentUser = user;
      notifyListeners();
    });
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_authSub?.cancel());
    _authSub = null;
    super.dispose();
  }

  /// Clears any displayed inline auth error message.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Signs in with an existing email & password account.
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _runAuthOperation(
      () => _repository.signInWithEmail(email: email, password: password),
    );
  }

  /// Creates and signs into a new email & password account.
  Future<AuthResult> createAccountWithEmail({
    required String name,
    required String email,
    required String password,
  }) {
    return _runAuthOperation(
      () => _repository.createAccountWithEmail(
        name: name,
        email: email,
        password: password,
      ),
    );
  }

  /// Sends a password reset email through the active repository.
  Future<AuthActionResult> sendPasswordResetEmail({
    required String email,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.sendPasswordResetEmail(email: email);
      if (!result.isSuccess) {
        _errorMessage = result.message;
      }
      return result;
    } catch (_) {
      const failure = AuthActionResult.failure(
        'Could not send password reset email. Please try again.',
      );
      _errorMessage = failure.message;
      return failure;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Signs in via the Google provider path.
  Future<AuthResult> signInWithGoogle({
    String? email,
    String? displayName,
  }) {
    return _runAuthOperation(
      () => _repository.signInWithGoogle(
        email: email,
        displayName: displayName,
      ),
    );
  }

  /// Signs out the active session while keeping offline manuals available.
  Future<void> signOut() async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.signOut();
      _currentUser = null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<AuthResult> _runAuthOperation(
    Future<AuthResult> Function() action,
  ) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await action();
      if (result.isSuccess) {
        _currentUser = result.user;
        _errorMessage = null;
      } else {
        _errorMessage = result.errorMessage ?? 'Unable to sign in right now.';
      }
      return result;
    } catch (_) {
      const failure = AuthResult.failure(
        'Could not complete sign in. Please try again.',
      );
      _errorMessage = failure.errorMessage;
      return failure;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
