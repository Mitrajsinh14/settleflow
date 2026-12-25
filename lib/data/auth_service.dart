import 'dart:convert';
import 'dart:io';

import '../domain/auth_user.dart';

/// Clean authentication abstraction so SettleFlow works offline right now
/// and can swap directly to Firebase Auth (Google Sign-In) without touching UI.
abstract class AuthService {
  Future<AuthUser?> loadSession();
  Future<AuthUser> signInWithGoogle({
    required String displayName,
    required String email,
  });
  Future<AuthUser> continueAsGuest();
  Future<void> signOut();
}

class InMemoryAuthService implements AuthService {
  InMemoryAuthService([this._user]);

  AuthUser? _user;

  @override
  Future<AuthUser?> loadSession() async => _user;

  @override
  Future<AuthUser> signInWithGoogle({
    required String displayName,
    required String email,
  }) async {
    _user = AuthUser(
      uid: 'google_${email.trim().toLowerCase().hashCode.abs()}',
      displayName: displayName.trim(),
      email: email.trim().toLowerCase(),
      provider: AuthProviderType.google,
      isLocalOnly: true,
    );
    return _user!;
  }

  @override
  Future<AuthUser> continueAsGuest() async {
    _user = const AuthUser(
      uid: 'guest_local',
      displayName: 'Aarav Mehta',
      email: 'offline@settleflow.local',
      provider: AuthProviderType.guest,
      isLocalOnly: true,
    );
    return _user!;
  }

  @override
  Future<void> signOut() async {
    _user = null;
  }
}

class LocalJsonAuthService implements AuthService {
  LocalJsonAuthService({String? filePath})
      : _filePath = filePath ?? '${Directory.systemTemp.path}/settleflow_auth_v1.json';

  final String _filePath;

  @override
  Future<AuthUser?> loadSession() async {
    try {
      final file = File(_filePath);
      if (!await file.exists()) return null;
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return AuthUser.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> _persist(AuthUser user) async {
    final file = File(_filePath);
    await file.writeAsString(jsonEncode(user.toJson()));
  }

  @override
  Future<AuthUser> signInWithGoogle({
    required String displayName,
    required String email,
  }) async {
    final user = AuthUser(
      uid: 'google_${email.trim().toLowerCase().hashCode.abs()}',
      displayName: displayName.trim(),
      email: email.trim().toLowerCase(),
      provider: AuthProviderType.google,
      isLocalOnly: true,
    );
    await _persist(user);
    return user;
  }

  @override
  Future<AuthUser> continueAsGuest() async {
    const user = AuthUser(
      uid: 'guest_local',
      displayName: 'Aarav Mehta',
      email: 'offline@settleflow.local',
      provider: AuthProviderType.guest,
      isLocalOnly: true,
    );
    await _persist(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    try {
      final file = File(_filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors on sign-out.
    }
  }
}
