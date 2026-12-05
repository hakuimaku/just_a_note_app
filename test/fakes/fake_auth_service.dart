import 'dart:async';

import 'package:just_a_note_app/services/auth_service.dart';

class FakeAuthService implements AuthService {
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();

  AuthUser? _currentUser;
  AuthUser? nextSignInUser;
  Object? signInError;
  int signInCalls = 0;
  int signOutCalls = 0;

  FakeAuthService({AuthUser? initialUser}) : _currentUser = initialUser;

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  void emitAuthState(AuthUser? user) {
    _currentUser = user;
    _controller.add(user);
  }

  @override
  Future<AuthUser?> signInWithGoogle() async {
    signInCalls++;
    if (signInError != null) {
      throw signInError!;
    }
    _currentUser = nextSignInUser;
    _controller.add(_currentUser);
    return _currentUser;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _currentUser = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}
