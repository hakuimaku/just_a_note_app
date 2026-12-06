// Mục đích: Kiểm thử nghiệp vụ quản lý cài đặt của SettingsViewModel, gồm tải/lưu cấu hình,
// hoàn tác (rollback) khi DB lỗi, chống ghi đè khi load chậm và chặn bấm trùng khi đặt lại/hoàn tác dữ liệu.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';

import '../../fakes/fake_settings_repository.dart';

void main() {
  group('SettingsViewModel', () {
    test('tải cấu hình cài đặt đã lưu từ repository', () async {
      final repo = FakeSettingsRepository(
        storedSettings: const AppSettings(
          accentColor: AppAccentColor.deepForest,
          sortOrder: NoteSortOrder.titleAsc,
          maxPreviewLines: 5,
          confirmBeforeDelete: false,
        ),
      );
      final vm = SettingsViewModel(repository: repo);
      // Chờ loadSettings() chạy trong constructor hoàn tất
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      expect(vm.settings.accentColor, AppAccentColor.deepForest);
      expect(vm.settings.sortOrder, NoteSortOrder.titleAsc);
      expect(vm.settings.maxPreviewLines, 5);
      expect(vm.settings.confirmBeforeDelete, isFalse);
    });

    test('không ghi xuống repository khi chọn lại đúng giá trị cài đặt hiện tại', () async {
      final repo = FakeSettingsRepository();
      final vm = SettingsViewModel(repository: repo);
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      await vm.setAccentColor(AppAccentColor.inkBlack);
      await vm.setSortOrder(NoteSortOrder.updatedDesc);
      await vm.setMaxPreviewLines(3);

      expect(repo.saveCalls, 0);
    });

    test('hoàn tác lại trạng thái cũ nếu lưu xuống repository bị lỗi', () async {
      final repo = FakeSettingsRepository();
      final vm = SettingsViewModel(repository: repo);
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      repo.throwOnSave = true;
      var notifications = 0;
      vm.addListener(() => notifications++);

      await vm.setMaxPreviewLines(5);

      // ViewModel cập nhật lạc quan (notify lần 1) rồi rollback khi DB lỗi (notify lần 2)
      expect(vm.settings.maxPreviewLines, 3);
      expect(notifications, 2);
    });

    test('không ghi đè thao tác của người dùng nếu loadSettings() ban đầu hoàn tất chậm', () async {
      // Giữ treo loadSettings() để mô phỏng người dùng đổi cài đặt trước khi DB đọc xong
      final loadCompleter = Completer<AppSettings>();
      final repo = FakeSettingsRepository()
        ..getSettingsCompleter = loadCompleter;

      final vm = SettingsViewModel(repository: repo);
      addTearDown(vm.dispose);

      await vm.setConfirmBeforeDelete(false);
      expect(vm.settings.confirmBeforeDelete, isFalse);

      // Cho loadSettings() hoàn tất sau cùng: cờ _hasUserModified phải chặn việc ghi đè ngược
      loadCompleter.complete(
        const AppSettings(confirmBeforeDelete: true, maxPreviewLines: 5),
      );
      await Future<void>.delayed(Duration.zero);

      expect(vm.settings.confirmBeforeDelete, isFalse);
      expect(vm.settings.maxPreviewLines, 3);
    });

    test('resetAllAppData đưa cài đặt về mặc định, tải lại dữ liệu và chặn bấm trùng khi đang chạy', () async {
      final repo = FakeSettingsRepository(
        storedSettings: const AppSettings(
          accentColor: AppAccentColor.deepTerracotta,
          maxPreviewLines: 5,
        ),
      );
      final vm = SettingsViewModel(repository: repo);
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      // Giữ lệnh reset đầu tiên đang chạy dở để kiểm tra cờ _isResettingData chặn lần gọi thứ hai
      final resetCompleter = Completer<void>();
      repo.resetCompleter = resetCompleter;

      var reloadCalls = 0;
      final firstCall = vm.resetAllAppData(
        onReloadData: () async => reloadCalls++,
      );
      final secondCall = await vm.resetAllAppData(
        onReloadData: () async => reloadCalls++,
      );

      expect(secondCall, isNull);

      resetCompleter.complete();
      final snapshot = await firstCall;

      expect(snapshot, isNotNull);
      expect(snapshot!.settings.accentColor, AppAccentColor.deepTerracotta);
      expect(vm.settings.accentColor, AppAccentColor.inkBlack);
      expect(vm.settings.maxPreviewLines, 3);
      expect(repo.resetCalls, 1);
      expect(reloadCalls, 1);
    });

    test('undoResetAppData khôi phục cài đặt từ bản chụp và chặn bấm trùng khi đang chạy', () async {
      final repo = FakeSettingsRepository(
        storedSettings: const AppSettings(
          accentColor: AppAccentColor.deepPlum,
          showCharacterCount: false,
        ),
      );
      final vm = SettingsViewModel(repository: repo);
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      final snapshot = await vm.resetAllAppData();
      expect(snapshot, isNotNull);
      expect(vm.settings.accentColor, AppAccentColor.inkBlack);

      // Giữ treo lần hoàn tác đầu tiên để kiểm tra lần gọi song song bị chặn (trả false)
      final restoreCompleter = Completer<void>();
      repo.restoreCompleter = restoreCompleter;

      var reloadCalls = 0;
      final firstUndo = vm.undoResetAppData(
        snapshot!,
        onReloadData: () async => reloadCalls++,
      );
      final concurrentUndo = await vm.undoResetAppData(
        snapshot,
        onReloadData: () async => reloadCalls++,
      );

      expect(concurrentUndo, isFalse);

      restoreCompleter.complete();
      final result = await firstUndo;

      expect(result, isTrue);
      expect(vm.settings.accentColor, AppAccentColor.deepPlum);
      expect(vm.settings.showCharacterCount, isFalse);
      expect(repo.restoreCalls, 1);
      expect(reloadCalls, 1);
    });

    test('setExportPath và resetExportPath cập nhật và khôi phục về Downloads mặc định', () async {
      final repo = FakeSettingsRepository();
      final vm = SettingsViewModel(repository: repo);
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      expect(vm.settings.exportPath, isNull);
      expect(vm.settings.exportPathLabel, isNull);

      await vm.setExportPath('content://tree/notes', label: 'Documents/Notes');
      expect(vm.settings.exportPath, 'content://tree/notes');
      expect(vm.settings.exportPathLabel, 'Documents/Notes');

      // Kiểm tra round-trip qua toMap / fromMap của AppSettings
      final restored = AppSettings.fromMap(vm.settings.toMap());
      expect(restored.exportPath, 'content://tree/notes');
      expect(restored.exportPathLabel, 'Documents/Notes');

      await vm.resetExportPath();
      expect(vm.settings.exportPath, isNull);
      expect(vm.settings.exportPathLabel, isNull);
    });
  });
}
