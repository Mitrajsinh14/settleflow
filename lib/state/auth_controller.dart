import 'package:flutter/foundation.dart';

import '../data/auth_service.dart';
import '../domain/auth_user.dart';

class AuthController extends ChangeNotifier {
  AuthController({required this._authService});

  final AuthService _authService;

  AuthUser? _user;
  bool _initialized = false;
  bool _isBusy = false;

  AuthUser? get user => _user;
  bool get initialized => _initialized;
  bool get isBusy => _isBusy;
  bool get isSignedIn => _user != null;

  Future<void> initialize() async {
    _isBusy = true;
    notifyListeners();
    _user = await _authService.loadSession();
    _initialized = true;
    _isBusy = false;
    notifyListeners();
  }

  Future<AuthUser> signInWithGoogle({
    required String displayName,
    required String email,
  }) async {
    _isBusy = true;
    notifyListeners();
    final user = await _authService.signInWithGoogle(
      displayName: displayName,
      email: email,
    );
    _user = user;
    _isBusy = false;
    notifyListeners();
    return user;
  }

  Future<AuthUser> continueAsGuest() async {
    _isBusy = true;
    notifyListeners();
    final user = await _authService.continueAsGuest();
    _user = user;
    _isBusy = false;
    notifyListeners();
    return user;
  }

  Future<void> signOut() async {
    _isBusy = true;
    notifyListeners();
    await _authService.signOut();
    _user = null;
    _isBusy = false;
    notifyListeners();
  }
}
