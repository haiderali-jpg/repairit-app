import 'package:flutter/foundation.dart';

import '../services/auth_repository.dart';

export '../services/auth_repository.dart';

/// Manages RepairIt's non-blocking, offline-safe authentication state.
///
/// Backed by any [AuthRepository] implementation (defaults to
/// [LocalAuthRepository] so builds require zero Firebase config).
class AuthProvider extends ChangeNotifier {
  /// Creates an auth state controller backed by [repository].
  AuthProvider({AuthRepository? repository})
      : _repository = repository ?? LocalAuthRepository();

  final AuthRepository _repository;

  AuthUser? _currentUser;
  bool _isBusy = false;
  String? _errorMessage;

  /// Active signed-in user profile, or null when browsing offline as a guest.
  AuthUser? get currentUser => _currentUser;

  /// True when an account session is active.
  bool get isSignedIn => _currentUser != null;

  /// True while an auth operation is running.
  bool get isBusy => _isBusy;

  /// Latest inline validation or auth error message, if any.
  String? get errorMessage => _errorMessage;

  /// Restores the active session from persistent storage on startup.
  Future<void> load() async {
    _currentUser = await _repository.loadActiveSession();
    _errorMessage = null;
    notifyListeners();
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

  /// Signs in via the Google provider path.
  Future<AuthResult> signInWithGoogle({
    required String email,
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
