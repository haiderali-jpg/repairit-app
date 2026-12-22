import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Identifies how the active RepairIt account authenticated.
enum AuthSignInMethod {
  emailPassword('email_password', 'Email'),
  google('google', 'Google');

  const AuthSignInMethod(this.key, this.label);

  /// Stable JSON serialization key.
  final String key;

  /// Human-readable provider badge label.
  final String label;

  /// Parses a serialized method key, falling back safely to [emailPassword].
  static AuthSignInMethod fromKey(String? raw) {
    if (raw == google.key) return google;
    return emailPassword;
  }
}

/// Signed-in user profile snapshot.
@immutable
class AuthUser {
  /// Creates an immutable authenticated user profile.
  const AuthUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.method,
    required this.signedInAt,
  });

  /// Stable local or remote account identifier.
  final String id;

  /// Normalized lowercase email address.
  final String email;

  /// Friendly display name shown in headers and Settings.
  final String displayName;

  /// Authentication provider used to create this session.
  final AuthSignInMethod method;

  /// Timestamp of when the current session started.
  final DateTime signedInAt;

  /// Derives 1–2 uppercase initials for compact avatar pills.
  String get initials {
    final trimmedName = displayName.trim();
    if (trimmedName.isNotEmpty) {
      final parts = trimmedName
          .split(RegExp(r'\s+'))
          .where((p) => p.isNotEmpty)
          .toList();
      if (parts.length >= 2) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      if (parts.isNotEmpty) {
        final word = parts.first;
        return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
      }
    }
    final trimmedEmail = email.trim();
    if (trimmedEmail.isNotEmpty) {
      return trimmedEmail[0].toUpperCase();
    }
    return 'R';
  }

  /// First token of [displayName] for compact header pills.
  String get firstName {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return 'Account';
    final parts = trimmed.split(RegExp(r'\s+'));
    return parts.first.isNotEmpty ? parts.first : 'Account';
  }

  /// Serializes this user profile to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'email': email,
      'displayName': displayName,
      'method': method.key,
      'signedInAt': signedInAt.toIso8601String(),
    };
  }

  /// Deserializes a user profile from a JSON map.
  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final rawDate = json['signedInAt'];
    final parsedDate =
        rawDate is String ? DateTime.tryParse(rawDate) : null;
    final email = (json['email'] as String?)?.trim().toLowerCase() ?? '';
    final rawName = (json['displayName'] as String?)?.trim() ?? '';
    return AuthUser(
      id: (json['id'] as String?)?.trim() ?? email,
      email: email,
      displayName: rawName.isNotEmpty ? rawName : email,
      method: AuthSignInMethod.fromKey(json['method'] as String?),
      signedInAt: parsedDate ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// Outcome returned by [AuthRepository] sign-in and account creation calls.
@immutable
class AuthResult {
  /// Creates a successful result holding [user].
  const AuthResult.success(AuthUser this.user) : errorMessage = null;

  /// Creates a failed result holding a user-friendly [errorMessage].
  const AuthResult.failure(String this.errorMessage) : user = null;

  /// Authenticated user when [isSuccess] is true.
  final AuthUser? user;

  /// User-facing inline error message when authentication fails.
  final String? errorMessage;

  /// True when authentication succeeded without error.
  bool get isSuccess => user != null && errorMessage == null;
}

/// Outcome returned by non-session actions such as password reset emails.
@immutable
class AuthActionResult {
  /// Creates a successful action outcome with a user-facing [message].
  const AuthActionResult.success(this.message) : isSuccess = true;

  /// Creates a failed action outcome with a user-facing [message].
  const AuthActionResult.failure(this.message) : isSuccess = false;

  /// True when the action succeeded.
  final bool isSuccess;

  /// Clear inline confirmation or error message.
  final String message;
}

/// Swappable authentication boundary for RepairIt.
///
/// Production builds inject `FirebaseAuthRepository` (Email/Password + Google
/// Sign-In backed by Firebase Auth). Widget tests and local unconfigured runs
/// inject [LocalAuthRepository] or a fake implementation so tests never require
/// live Firebase initialization.
abstract interface class AuthRepository {
  /// True when Google Sign-In launches the native OAuth provider directly.
  bool get usesNativeGoogleSignIn;

  /// Broadcasts session changes from the underlying authentication provider.
  Stream<AuthUser?> get authStateChanges;

  /// Restores the active persisted session, or returns null when signed out.
  Future<AuthUser?> loadActiveSession();

  /// Signs in an existing account using email and password.
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  });

  /// Registers a new account using display name, email, and password.
  Future<AuthResult> createAccountWithEmail({
    required String name,
    required String email,
    required String password,
  });

  /// Sends a password reset email to the given address.
  Future<AuthActionResult> sendPasswordResetEmail({required String email});

  /// Signs in with a Google account.
  ///
  /// Native Firebase implementations trigger the OS account picker directly and
  /// ignore [email] / [displayName]; local/test implementations may accept them.
  Future<AuthResult> signInWithGoogle({
    String? email,
    String? displayName,
  });

  /// Signs out the active session.
  Future<void> signOut();
}

/// Offline-first [AuthRepository] backed by versioned `SharedPreferences` JSON.
///
/// Stores salted deterministic password digests rather than plaintext passwords,
/// recovers cleanly from corrupt JSON, and never throws raw exceptions to UI.
class LocalAuthRepository implements AuthRepository {
  /// Creates a local repository with optional injected [preferences].
  LocalAuthRepository({SharedPreferences? preferences})
      : _preferences = preferences;

  /// Versioned persistence key for local accounts and active session.
  static const String storageKey = 'repairit_auth_v1';

  /// Current JSON envelope schema version.
  static const int currentSchemaVersion = 1;

  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    _preferences ??= await SharedPreferences.getInstance();
    return _preferences!;
  }

  /// Validates basic email format.
  static bool isValidEmail(String email) {
    return _emailPattern.hasMatch(email.trim().toLowerCase());
  }

  /// Derives a readable fallback name from an email's local part.
  static String displayNameFromEmail(String email) {
    final local = email.split('@').first;
    final parts = local
        .split(RegExp(r'[._\-+]+'))
        .where((p) => p.isNotEmpty)
        .map((p) => '${p[0].toUpperCase()}${p.length > 1 ? p.substring(1) : ''}')
        .toList();
    if (parts.isEmpty) return 'RepairIt User';
    return parts.join(' ');
  }

  /// Pure-Dart multi-round salted FNV-1a digest so plaintext passwords are
  /// never persisted in `SharedPreferences`.
  static String _hashPassword(String normalizedEmail, String password) {
    final bytes = utf8.encode('repairit_v1::$normalizedEmail::$password');
    var h1 = 0x811c9dc5;
    var h2 = 0x01000193;
    for (var round = 0; round < 4; round++) {
      for (final b in bytes) {
        h1 ^= (b + round) & 0xff;
        h1 = (h1 * 0x01000193) & 0xffffffff;
        h2 ^= ((b ^ (round * 31)) & 0xff);
        h2 = ((h2 << 5) | (h2 >> 27)) & 0xffffffff;
        h2 = (h2 * 0x85ebca6b) & 0xffffffff;
      }
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}'
        '${h2.toRadixString(16).padLeft(8, '0')}';
  }

  Future<Map<String, dynamic>> _readEnvelope() async {
    final prefs = await _prefs();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.trim().isEmpty) {
      return _emptyEnvelope();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return _emptyEnvelope();
      }
      final map = Map<String, dynamic>.from(decoded);
      if (map['schemaVersion'] != currentSchemaVersion) {
        return _emptyEnvelope();
      }
      final rawAccounts = map['accounts'];
      final accounts = rawAccounts is Map
          ? Map<String, dynamic>.from(rawAccounts)
          : <String, dynamic>{};
      return <String, dynamic>{
        'schemaVersion': currentSchemaVersion,
        'accounts': accounts,
        'activeUser': map['activeUser'],
      };
    } on FormatException {
      final empty = _emptyEnvelope();
      await prefs.setString(storageKey, jsonEncode(empty));
      return empty;
    }
  }

  Map<String, dynamic> _emptyEnvelope() {
    return <String, dynamic>{
      'schemaVersion': currentSchemaVersion,
      'accounts': <String, dynamic>{},
      'activeUser': null,
    };
  }

  Future<void> _writeEnvelope(Map<String, dynamic> envelope) async {
    final prefs = await _prefs();
    await prefs.setString(storageKey, jsonEncode(envelope));
  }

  @override
  bool get usesNativeGoogleSignIn => false;

  @override
  Stream<AuthUser?> get authStateChanges => const Stream<AuthUser?>.empty();

  @override
  Future<AuthUser?> loadActiveSession() async {
    final envelope = await _readEnvelope();
    final rawUser = envelope['activeUser'];
    if (rawUser is Map<String, dynamic>) {
      return AuthUser.fromJson(rawUser);
    }
    if (rawUser is Map) {
      return AuthUser.fromJson(Map<String, dynamic>.from(rawUser));
    }
    return null;
  }

  @override
  Future<AuthResult> createAccountWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!isValidEmail(normalizedEmail)) {
      return const AuthResult.failure('Enter a valid email address.');
    }
    if (password.length < 6) {
      return const AuthResult.failure(
        'Password must be at least 6 characters.',
      );
    }

    final envelope = await _readEnvelope();
    final accounts = Map<String, dynamic>.from(
      envelope['accounts'] as Map<String, dynamic>,
    );
    if (accounts.containsKey(normalizedEmail)) {
      return const AuthResult.failure(
        'An account with this email already exists. Try signing in.',
      );
    }

    final trimmedName = name.trim();
    final resolvedName =
        trimmedName.isNotEmpty ? trimmedName : displayNameFromEmail(normalizedEmail);
    final now = DateTime.now();
    final user = AuthUser(
      id: 'local_${normalizedEmail.hashCode.abs()}',
      email: normalizedEmail,
      displayName: resolvedName,
      method: AuthSignInMethod.emailPassword,
      signedInAt: now,
    );

    accounts[normalizedEmail] = <String, dynamic>{
      'id': user.id,
      'email': user.email,
      'displayName': user.displayName,
      'passwordHash': _hashPassword(normalizedEmail, password),
      'createdAt': now.toIso8601String(),
    };

    envelope['accounts'] = accounts;
    envelope['activeUser'] = user.toJson();
    await _writeEnvelope(envelope);
    return AuthResult.success(user);
  }

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!isValidEmail(normalizedEmail)) {
      return const AuthResult.failure('Enter a valid email address.');
    }
    if (password.length < 6) {
      return const AuthResult.failure(
        'Password must be at least 6 characters.',
      );
    }

    final envelope = await _readEnvelope();
    final accounts = Map<String, dynamic>.from(
      envelope['accounts'] as Map<String, dynamic>,
    );
    final rawAccount = accounts[normalizedEmail];
    if (rawAccount is! Map) {
      return const AuthResult.failure(
        'No local account found for this email. Switch to Create account.',
      );
    }

    final account = Map<String, dynamic>.from(rawAccount);
    final expectedHash = account['passwordHash'] as String?;
    final providedHash = _hashPassword(normalizedEmail, password);
    if (expectedHash == null || expectedHash != providedHash) {
      return const AuthResult.failure(
        'Incorrect password. Please check and try again.',
      );
    }

    final user = AuthUser(
      id: (account['id'] as String?) ?? 'local_${normalizedEmail.hashCode.abs()}',
      email: normalizedEmail,
      displayName: (account['displayName'] as String?)?.trim().isNotEmpty == true
          ? (account['displayName'] as String).trim()
          : displayNameFromEmail(normalizedEmail),
      method: AuthSignInMethod.emailPassword,
      signedInAt: DateTime.now(),
    );

    envelope['activeUser'] = user.toJson();
    await _writeEnvelope(envelope);
    return AuthResult.success(user);
  }

  @override
  Future<AuthActionResult> sendPasswordResetEmail({
    required String email,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!isValidEmail(normalizedEmail)) {
      return const AuthActionResult.failure('Enter a valid email address.');
    }
    return AuthActionResult.success(
      'Password reset instructions prepared for $normalizedEmail.',
    );
  }

  @override
  Future<AuthResult> signInWithGoogle({
    String? email,
    String? displayName,
  }) async {
    final normalizedEmail = (email ?? '').trim().toLowerCase();
    if (!isValidEmail(normalizedEmail)) {
      return const AuthResult.failure('Enter a valid Google email address.');
    }

    final trimmedName = displayName?.trim() ?? '';
    final resolvedName =
        trimmedName.isNotEmpty ? trimmedName : displayNameFromEmail(normalizedEmail);
    final user = AuthUser(
      id: 'google_${normalizedEmail.hashCode.abs()}',
      email: normalizedEmail,
      displayName: resolvedName,
      method: AuthSignInMethod.google,
      signedInAt: DateTime.now(),
    );

    final envelope = await _readEnvelope();
    envelope['activeUser'] = user.toJson();
    await _writeEnvelope(envelope);
    return AuthResult.success(user);
  }

  @override
  Future<void> signOut() async {
    final envelope = await _readEnvelope();
    envelope['activeUser'] = null;
    await _writeEnvelope(envelope);
  }
}
