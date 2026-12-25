import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_a_note_app/repositories/settings_repository.dart';
import 'package:just_a_note_app/services/auth_service.dart';
import 'package:just_a_note_app/services/sync_service.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthService _authService;
  final SyncService? syncService;
  final SettingsRepository _settingsRepository;
  StreamSubscription<AuthUser?>? _subscription;

  AuthUser? _currentUser;
  AuthUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  DateTime? _lastSyncAt;
  DateTime? get lastSyncAt => _lastSyncAt;

  String? _syncError;
  String? get syncError => _syncError;

  AuthViewModel({
    AuthService? authService,
    this.syncService,
    SettingsRepository? settingsRepository,
  }) : _authService = authService ?? AuthService(),
       _settingsRepository = settingsRepository ?? SettingsRepository() {
    _currentUser = _authService.currentUser;
    _subscription = _authService.authStateChanges.listen((user) {
      _currentUser = user;
      notifyListeners();
    });
    _loadLastSyncAt();
  }

  Future<void> _loadLastSyncAt() async {
    try {
      _lastSyncAt = await _settingsRepository.getLastSyncAt();
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> syncNow({
    required Future<DateTime> Function(Future<DateTime> Function())
    syncAndReloadNotes,
    required Future<void> Function() onSynced,
  }) async {
    final uid = _currentUser?.uid;
    if (uid == null || _isSyncing) return false;
    _isSyncing = true;
    _syncError = null;
    notifyListeners();
    try {
      final service = syncService ?? SyncService();
      final syncTime = await syncAndReloadNotes(() => service.syncAll(uid));
      _lastSyncAt = syncTime;
      await onSynced();
      return true;
    } catch (e) {
      _syncError = 'Đồng bộ thất bại. Vui lòng kiểm tra mạng và thử lại.';
      debugPrint('AuthViewModel.syncNow error: $e');
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<bool> signInWithGoogle() async {
    if (_isLoading) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final user = await _authService.signInWithGoogle();
      _currentUser = user ?? _authService.currentUser;
      return user != null;
    } catch (e) {
      _errorMessage = 'Đăng nhập Google thất bại. Vui lòng thử lại.';
      debugPrint('AuthViewModel.signInWithGoogle error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authService.signOut();
      _currentUser = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
