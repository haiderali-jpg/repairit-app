import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:google_sign_in/google_sign_in.dart';

import 'auth_repository.dart';

/// Production [AuthRepository] backed by Firebase Authentication and
/// `google_sign_in` (`^7.2.0` singleton Credential Manager API).
///
/// Underlying plugin instances are resolved lazily so constructing this class
/// in widget or unit tests never throws if Firebase has not been initialized.
class FirebaseAuthRepository implements AuthRepository {
  /// Creates a Firebase-backed auth repository with optional test overrides.
  FirebaseAuthRepository({
    fb.FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
  })  : _firebaseAuthOverride = firebaseAuth,
        _googleSignInOverride = googleSignIn;

  final fb.FirebaseAuth? _firebaseAuthOverride;
  final GoogleSignIn? _googleSignInOverride;
  bool _googleInitialized = false;

  fb.FirebaseAuth get _auth => _firebaseAuthOverride ?? fb.FirebaseAuth.instance;
  GoogleSignIn get _google => _googleSignInOverride ?? GoogleSignIn.instance;

  @override
  bool get usesNativeGoogleSignIn => true;

  @override
  Stream<AuthUser?> get authStateChanges {
    return _auth.authStateChanges().map(_mapUser);
  }

  AuthUser? _mapUser(fb.User? user) {
    if (user == null) return null;
    final email = (user.email ?? '').trim().toLowerCase();
    final isGoogle = user.providerData.any(
      (info) => info.providerId == 'google.com',
    );
    final rawName = (user.displayName ?? '').trim();
    final resolvedName = rawName.isNotEmpty
        ? rawName
        : (email.isNotEmpty
            ? LocalAuthRepository.displayNameFromEmail(email)
            : 'RepairIt User');

    return AuthUser(
      id: user.uid,
      email: email,
      displayName: resolvedName,
      method: isGoogle ? AuthSignInMethod.google : AuthSignInMethod.emailPassword,
      signedInAt: user.metadata.lastSignInTime ?? DateTime.now(),
    );
  }

  @override
  Future<AuthUser?> loadActiveSession() async {
    return _mapUser(_auth.currentUser);
  }

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!LocalAuthRepository.isValidEmail(normalizedEmail)) {
      return const AuthResult.failure('Enter a valid email address.');
    }
    if (password.length < 6) {
      return const AuthResult.failure(
        'Password must be at least 6 characters.',
      );
    }

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      final mapped = _mapUser(credential.user);
      if (mapped == null) {
        return const AuthResult.failure('Could not load signed-in account.');
      }
      return AuthResult.success(mapped);
    } on fb.FirebaseAuthException catch (e) {
      return AuthResult.failure(_friendlyFirebaseError(e));
    } catch (_) {
      return const AuthResult.failure(
        'Unable to sign in right now. Check your connection and try again.',
      );
    }
  }

  @override
  Future<AuthResult> createAccountWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!LocalAuthRepository.isValidEmail(normalizedEmail)) {
      return const AuthResult.failure('Enter a valid email address.');
    }
    if (password.length < 6) {
      return const AuthResult.failure(
        'Password must be at least 6 characters.',
      );
    }

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      var fbUser = credential.user;
      final trimmedName = name.trim();
      if (fbUser != null && trimmedName.isNotEmpty) {
        await fbUser.updateDisplayName(trimmedName);
        await fbUser.reload();
        fbUser = _auth.currentUser ?? fbUser;
      }
      final mapped = _mapUser(fbUser);
      if (mapped == null) {
        return const AuthResult.failure('Account created, please sign in.');
      }
      return AuthResult.success(mapped);
    } on fb.FirebaseAuthException catch (e) {
      return AuthResult.failure(_friendlyFirebaseError(e));
    } catch (_) {
      return const AuthResult.failure(
        'Unable to create your account right now. Please try again.',
      );
    }
  }

  @override
  Future<AuthActionResult> sendPasswordResetEmail({
    required String email,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!LocalAuthRepository.isValidEmail(normalizedEmail)) {
      return const AuthActionResult.failure('Enter a valid email address.');
    }

    try {
      await _auth.sendPasswordResetEmail(email: normalizedEmail);
      return AuthActionResult.success(
        'Password reset link sent to $normalizedEmail. Check your inbox.',
      );
    } on fb.FirebaseAuthException catch (e) {
      return AuthActionResult.failure(_friendlyFirebaseError(e));
    } catch (_) {
      return const AuthActionResult.failure(
        'Could not send reset email right now. Please try again.',
      );
    }
  }

  @override
  Future<AuthResult> signInWithGoogle({
    String? email,
    String? displayName,
  }) async {
    try {
      if (!_googleInitialized) {
        await _google.initialize();
        _googleInitialized = true;
      }

      const scopes = <String>['email', 'profile'];
      final googleUser = await _google.authenticate(scopeHint: scopes);
      final idToken = googleUser.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        return const AuthResult.failure(
          'Google Sign-In did not return an ID token. Check Web OAuth client config.',
        );
      }

      String? accessToken;
      try {
        final clientAuth =
            await googleUser.authorizationClient.authorizationForScopes(scopes);
        accessToken = clientAuth?.accessToken;
      } catch (_) {
        // Optional for Firebase Auth when idToken is present.
      }

      final credential = fb.GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: accessToken,
      );
      final result = await _auth.signInWithCredential(credential);
      final mapped = _mapUser(result.user);
      if (mapped == null) {
        return const AuthResult.failure('Could not complete Google sign-in.');
      }
      return AuthResult.success(mapped);
    } on GoogleSignInException catch (e) {
      switch (e.code) {
        case GoogleSignInExceptionCode.canceled:
          return const AuthResult.failure('Google sign-in was cancelled.');
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          return const AuthResult.failure(
            'Google Sign-In configuration error. Verify SHA-1 and Web OAuth client.',
          );
        case GoogleSignInExceptionCode.interrupted:
          return const AuthResult.failure(
            'Google sign-in was interrupted. Please try again.',
          );
        case GoogleSignInExceptionCode.uiUnavailable:
          return const AuthResult.failure(
            'Google Sign-In dialog is unavailable on this device right now.',
          );
        default:
          final desc = e.description?.trim();
          return AuthResult.failure(
            (desc != null && desc.isNotEmpty)
                ? desc
                : 'Google sign-in failed. Please try again.',
          );
      }
    } on fb.FirebaseAuthException catch (e) {
      return AuthResult.failure(_friendlyFirebaseError(e));
    } catch (_) {
      return const AuthResult.failure(
        'Google sign-in failed. Check your connection and try again.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    if (_googleInitialized) {
      try {
        await _google.signOut();
      } catch (_) {
        // Best-effort Google session cleanup.
      }
    }
  }

  String _friendlyFirebaseError(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Incorrect email or password. Please check and try again.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Try signing in.';
      case 'weak-password':
        return 'Choose a stronger password (at least 6 characters).';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a moment and try again.';
      case 'network-request-failed':
        return 'Network unavailable. Check your connection and try again.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled in Firebase Auth.';
      default:
        final msg = e.message?.trim();
        return (msg != null && msg.isNotEmpty)
            ? msg
            : 'Authentication failed. Please try again.';
    }
  }
}
