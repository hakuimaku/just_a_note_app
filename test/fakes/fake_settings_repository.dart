// Mục đích: Giả lập SettingsRepository lưu trên RAM, hỗ trợ tạo lỗi ghi DB và
// trì hoãn Future bằng Completer để kiểm thử rollback và chặn thao tác trùng lặp.

import 'dart:async';

import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/repositories/settings_repository.dart';

// Bản giả lập SettingsRepository cho phép chủ động tạo lỗi (throwOnSave) hoặc
// giữ treo Future bằng Completer để kiểm thử các tình huống race condition / bấm trùng.
class FakeSettingsRepository implements SettingsRepository {
  AppSettings storedSettings;
  bool throwOnSave = false;

  // Nếu được gán, hàm tương ứng sẽ chờ đến khi test gọi completer.complete()
  Completer<AppSettings>? getSettingsCompleter;
  Completer<void>? resetCompleter;
  Completer<void>? restoreCompleter;

  int saveCalls = 0;
  int resetCalls = 0;
  int restoreCalls = 0;

  FakeSettingsRepository({this.storedSettings = const AppSettings()});

  @override
  Future<AppSettings> getSettings() async {
    if (getSettingsCompleter != null) {
      return getSettingsCompleter!.future;
    }
    return storedSettings;
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    saveCalls++;
    if (throwOnSave) {
      throw StateError('Giả lập lỗi khi lưu SQLite');
    }
    storedSettings = settings;
  }

  @override
  Future<AppDataSnapshot> resetAndCreateBackup(
    AppSettings currentSettings,
  ) async {
    resetCalls++;
    if (resetCompleter != null) {
      await resetCompleter!.future;
    }
    storedSettings = const AppSettings();
    return AppDataSnapshot(
      noteRows: const [],
      tagRows: const [],
      noteTagRows: const [],
      settings: currentSettings,
    );
  }

  DateTime? storedUpdatedAt;
  DateTime? storedLastSyncAt;

  @override
  Future<void> restoreBackup(AppDataSnapshot snapshot) async {
    restoreCalls++;
    if (restoreCompleter != null) {
      await restoreCompleter!.future;
    }
    storedSettings = snapshot.settings;
  }

  @override
  Future<DateTime?> getSettingsUpdatedAt() async => storedUpdatedAt;

  @override
  Future<void> saveSettingsFromSync(
    AppSettings settings,
    DateTime updatedAt,
  ) async {
    storedSettings = settings;
    storedUpdatedAt = updatedAt;
  }

  @override
  Future<DateTime?> getLastSyncAt() async => storedLastSyncAt;

  @override
  Future<void> saveLastSyncAt(DateTime time) async {
    storedLastSyncAt = time;
  }
}
