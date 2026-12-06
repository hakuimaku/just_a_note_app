import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/debug/debug_tools_section.dart';
import 'package:just_a_note_app/services/note_export_service.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/confirm_delete_note_dialog.dart';
import 'package:just_a_note_app/ui/views/settings/manage_tags_sheet.dart';
import 'package:just_a_note_app/ui/views/settings/settings_dialogs.dart';
import 'package:just_a_note_app/ui/views/settings/settings_widgets.dart';
import 'package:just_a_note_app/ui/viewModels/auth_view_model.dart';

class SettingsScreen extends StatelessWidget {
  final SettingsViewModel settingsViewModel;
  final NoteViewModel noteViewModel;
  final TagViewModel tagViewModel;
  final TodoViewModel todoViewModel;
  final AuthViewModel authViewModel;
  final NoteExportService? exportService;
  const SettingsScreen({
    super.key,
    required this.settingsViewModel,
    required this.noteViewModel,
    required this.tagViewModel,
    required this.todoViewModel,
    required this.authViewModel,
    this.exportService,
  });

  Future<void> _handleExportPathTap(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final settings = settingsViewModel.settings;
    final service = exportService ?? NoteExportService();

    if (settings.exportPath != null) {
      final action = await SettingsDialogs.showExportPathActionDialog(
        context,
        currentLabel:
            settings.exportPathLabel ?? NoteExportService.defaultDirectoryLabel,
      );
      if (action == null) return;
      if (action == ExportPathAction.resetDefault) {
        await settingsViewModel.resetExportPath();
        if (!messenger.mounted) return;
        messenger
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text('Đã đặt lại thư mục xuất về Downloads (Mặc định)'),
              duration: Duration(seconds: 2),
            ),
          );
        return;
      }
    }

    try {
      final picked = await service.pickExportDirectory();
      if (picked == null) return;
      await settingsViewModel.setExportPath(picked.uri, label: picked.label);
      if (!messenger.mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Đã chọn thư mục xuất: ${picked.label}'),
            duration: const Duration(seconds: 2),
          ),
        );
    } on NoteExportException catch (e) {
      if (!messenger.mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(e.message),
            duration: const Duration(seconds: 3),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.colorScheme.primary;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return ListenableBuilder(
      listenable: Listenable.merge([
        settingsViewModel,
        noteViewModel,
        tagViewModel,
        authViewModel,
      ]),
      builder: (context, _) {
        final settings = settingsViewModel.settings;
        final noteCount = noteViewModel.noteCount;
        final archiveCount = noteViewModel.archiveCount;
        final trashCount = noteViewModel.trashCount;
        final tagCount = tagViewModel.tags.length;
        final user = authViewModel.currentUser;

        return SingleChildScrollView(
          padding: AppInsets.page,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SettingsSectionHeader(title: 'Tài khoản'),
              const SizedBox(height: AppSpacing.md),
              SettingsGroupCard(
                children: [
                  if (user == null)
                    ListTile(
                      enabled: !authViewModel.isLoading,
                      leading: Icon(Icons.login_rounded, color: primary),
                      title: Text(
                        authViewModel.isLoading
                            ? 'Đang đăng nhập...'
                            : 'Đăng nhập với Google',
                        style: textTheme.bodyLarge,
                      ),
                      subtitle: Text(
                        'Chuẩn bị cho tính năng sao lưu và đồng bộ dữ liệu',
                        style: textTheme.bodySmall,
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: semantic.textMuted,
                      ),
                      onTap: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final ok = await authViewModel.signInWithGoogle();
                        if (!messenger.mounted) return;
                        if (ok) {
                          messenger
                            ..clearSnackBars()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Đã đăng nhập: ${authViewModel.currentUser?.email ?? ''}',
                                ),
                              ),
                            );
                        } else if (authViewModel.errorMessage != null) {
                          messenger
                            ..clearSnackBars()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(authViewModel.errorMessage!),
                              ),
                            );
                        }
                      },
                    )
                  else ...[
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: primary.withValues(alpha: 0.12),
                        backgroundImage: user.photoUrl != null
                            ? NetworkImage(user.photoUrl!)
                            : null,
                        onBackgroundImageError: user.photoUrl != null
                            ? (_, _) {}
                            : null,
                        child: user.photoUrl == null
                            ? Icon(Icons.person_rounded, color: primary)
                            : null,
                      ),
                      title: Text(
                        user.displayName ?? 'Tài khoản Google',
                        style: textTheme.bodyLarge,
                      ),
                      subtitle: Text(
                        user.email ?? '',
                        style: textTheme.bodySmall,
                      ),
                      trailing: TextButton(
                        onPressed: authViewModel.isLoading
                            ? null
                            : () async {
                                final messenger = ScaffoldMessenger.of(context);
                                final confirmed =
                                    await SettingsDialogs.showSignOutConfirmDialog(
                                      context,
                                      email: user.email,
                                    );
                                if (!confirmed) return;
                                await authViewModel.signOut();
                                if (!messenger.mounted) return;
                                messenger
                                  ..clearSnackBars()
                                  ..showSnackBar(
                                    const SnackBar(
                                      content: Text('Đã đăng xuất'),
                                    ),
                                  );
                              },
                        child: const Text('Đăng xuất'),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      enabled: !authViewModel.isSyncing,
                      leading: authViewModel.isSyncing
                          ? SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: primary,
                              ),
                            )
                          : Icon(Icons.sync_rounded, color: primary),
                      title: Text(
                        authViewModel.isSyncing
                            ? 'Đang đồng bộ dữ liệu...'
                            : 'Sao lưu / Đồng bộ ngay',
                        style: textTheme.bodyLarge,
                      ),
                      subtitle: Text(
                        authViewModel.lastSyncAt != null
                            ? 'Đồng bộ gần nhất: ${DateFormat('dd/MM/yyyy HH:mm').format(authViewModel.lastSyncAt!)}'
                            : 'Chưa từng đồng bộ lên đám mây',
                        style: textTheme.bodySmall,
                      ),
                      trailing: Icon(
                        Icons.cloud_upload_outlined,
                        color: semantic.textMuted,
                      ),
                      onTap: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final ok = await authViewModel.syncNow(
                          onSynced: () async {
                            await tagViewModel.loadTags();
                            await noteViewModel.loadNotes();
                            await todoViewModel.reload();
                            await settingsViewModel.loadSettings();
                          },
                        );
                        if (!messenger.mounted) return;
                        messenger
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Đã sao lưu & đồng bộ dữ liệu thành công!'
                                    : (authViewModel.syncError ??
                                          'Đồng bộ thất bại'),
                              ),
                            ),
                          );
                      },
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              const SettingsSectionHeader(title: 'Tổng quan lưu trữ cục bộ'),
              const SizedBox(height: AppSpacing.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  // Chia 2 cột đều nhau, tự xuống dòng linh hoạt nếu sau này thêm thẻ To-do
                  final cardWidth = (constraints.maxWidth - AppSpacing.md) / 2;
                  return Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: [
                      SizedBox(
                        width: cardWidth,
                        child: SettingsStatCard(
                          icon: Icons.sticky_note_2_rounded,
                          label: 'Ghi chú',
                          count: noteCount,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: SettingsStatCard(
                          icon: Icons.archive,
                          label: 'Lưu trữ',
                          count: archiveCount,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: SettingsStatCard(
                          icon: Icons.delete,
                          label: 'Thùng rác',
                          count: trashCount,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: SettingsStatCard(
                          icon: Icons.label,
                          label: 'Nhãn',
                          count: tagCount,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xxl),

              const SettingsSectionHeader(title: 'Hiển thị & Sắp xếp'),
              const SizedBox(height: AppSpacing.md),
              SettingsGroupCard(
                children: [
                  SettingsAccentColorTile(
                    selectedColor: settings.accentColor,
                    onSelected: settingsViewModel.setAccentColor,
                  ),
                  const Divider(),
                  ListTile(
                    leading: Icon(Icons.sort_rounded, color: primary),
                    title: Text(
                      'Sắp xếp ghi chú theo',
                      style: textTheme.bodyLarge,
                    ),
                    subtitle: Text(
                      settings.sortOrder.label,
                      style: textTheme.bodySmall,
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: semantic.textMuted,
                    ),
                    onTap: () => SettingsDialogs.showSortOrderDialog(
                      context,
                      settingsViewModel,
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: Icon(Icons.wrap_text_rounded, color: primary),
                    title: Text(
                      'Số dòng xem trước trên thẻ',
                      style: textTheme.bodyLarge,
                    ),
                    subtitle: Text(
                      'Tối đa ${settings.maxPreviewLines} dòng nội dung',
                      style: textTheme.bodySmall,
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: semantic.textMuted,
                    ),
                    onTap: () => SettingsDialogs.showPreviewLinesDialog(
                      context,
                      settingsViewModel,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),

              const SettingsSectionHeader(title: 'Thao tác Ghi chú'),
              const SizedBox(height: AppSpacing.md),
              SettingsGroupCard(
                children: [
                  SwitchListTile(
                    secondary: Icon(Icons.help_rounded, color: primary),
                    title: Text(
                      'Hỏi xác nhận trước khi xóa',
                      style: textTheme.bodyLarge,
                    ),
                    subtitle: Text(
                      'Hiện hộp thoại xác nhận khi chuyển ghi chú vào Thùng rác',
                      style: textTheme.bodySmall,
                    ),
                    value: settings.confirmBeforeDelete,
                    onChanged: settingsViewModel.setConfirmBeforeDelete,
                  ),
                  const Divider(),
                  SwitchListTile(
                    secondary: Icon(Icons.keyboard, color: primary),
                    title: Text(
                      'Tự bật bàn phím khi mở ghi chú cũ',
                      style: textTheme.bodyLarge,
                    ),
                    subtitle: Text(
                      'Khi tắt, mở ghi chú cũ sẽ ở chế độ đọc trước',
                      style: textTheme.bodySmall,
                    ),
                    value: settings.autoFocusOnEdit,
                    onChanged: settingsViewModel.setAutoFocusOnEdit,
                  ),
                  const Divider(),
                  SwitchListTile(
                    secondary: Icon(Icons.text_fields_rounded, color: primary),
                    title: Text(
                      'Hiển thị bộ đếm số ký tự',
                      style: textTheme.bodyLarge,
                    ),
                    subtitle: Text(
                      'Hiện tổng số ký tự nội dung trong màn hình soạn thảo',
                      style: textTheme.bodySmall,
                    ),
                    value: settings.showCharacterCount,
                    onChanged: settingsViewModel.setShowCharacterCount,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),

              const SettingsSectionHeader(title: 'Quản lý Nhãn & Dữ liệu'),
              const SizedBox(height: AppSpacing.md),
              SettingsGroupCard(
                children: [
                  ListTile(
                    leading: Icon(Icons.label, color: primary),
                    title: Text(
                      'Quản lý và xóa nhãn dán',
                      style: textTheme.bodyLarge,
                    ),
                    subtitle: Text(
                      'Đang có $tagCount nhãn',
                      style: textTheme.bodySmall,
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: semantic.textMuted,
                    ),
                    onTap: () => ManageTagsSheet.show(context, tagViewModel),
                  ),
                  const Divider(),
                  ListTile(
                    leading: Icon(Icons.folder, color: primary),
                    title: Text(
                      'Thư mục xuất ghi chú (.txt)',
                      style: textTheme.bodyLarge,
                    ),
                    subtitle: Text(
                      settings.exportPathLabel ?? 'Downloads (Mặc định)',
                      style: textTheme.bodySmall,
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: semantic.textMuted,
                    ),
                    onTap: () => _handleExportPathTap(context),
                  ),
                  const Divider(),
                  ListTile(
                    leading: Icon(
                      Icons.restart_alt_rounded,
                      color: semantic.danger,
                    ),
                    title: Text(
                      'Đặt lại toàn bộ dữ liệu ứng dụng',
                      style: textTheme.bodyLarge?.copyWith(
                        color: semantic.danger,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      'Xóa vĩnh viễn tất cả ghi chú, công việc, nhãn và khôi phục cài đặt gốc',
                      style: textTheme.bodySmall,
                    ),
                    onTap: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final shouldReset = await ConfirmDelete.show(
                        context,
                        message: 'Bạn có chắc chắn muốn xóa toàn bộ dữ liệu (Ghi chú, Công việc, Lưu trữ, Thùng rác, Nhãn) và khôi phục cài đặt mặc định không?',
                      );
                      if (shouldReset == true) {
                        Future<void> reloadAll() async {
                          await noteViewModel.loadNotes();
                          await tagViewModel.loadTags();
                          await todoViewModel.reload();
                          await todoViewModel.syncAllNotifications();
                        }

                        try {
                          final snapshot = await settingsViewModel
                              .resetAllAppData(onReloadData: reloadAll);
                          if (snapshot == null || !messenger.mounted) return;
                          messenger
                            ..clearSnackBars()
                            ..showSnackBar(
                              SnackBar(
                                content: const Text(
                                  'Đã đặt lại toàn bộ dữ liệu ứng dụng!',
                                ),
                                duration: const Duration(seconds: 4),
                                persist: false,
                                action: SnackBarAction(
                                  label: 'Hoàn tác',
                                  onPressed: () async {
                                    try {
                                      await settingsViewModel.undoResetAppData(
                                        snapshot,
                                        onReloadData: reloadAll,
                                      );
                                    } catch (_) {
                                      if (!messenger.mounted) return;
                                      messenger
                                        ..clearSnackBars()
                                        ..showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Không thể hoàn tác dữ liệu. Vui lòng thử lại.',
                                            ),
                                            duration: Duration(seconds: 3),
                                          ),
                                        );
                                    }
                                  },
                                ),
                              ),
                            );
                        } catch (_) {
                          if (!messenger.mounted) return;
                          messenger
                            ..clearSnackBars()
                            ..showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Không thể đặt lại dữ liệu. Vui lòng thử lại.',
                                ),
                                duration: Duration(seconds: 3),
                              ),
                            );
                        }
                      }
                    },
                  ),
                ],
              ),
              // Debug tools, xoá nó khi release bản chính thức
              if (kDebugMode)
                DebugToolsSection(
                  noteViewModel: noteViewModel,
                  tagViewModel: tagViewModel,
                  todoViewModel: todoViewModel,
                ),
              const SizedBox(height: AppSpacing.xxxl),
            ],
          ),
        );
      },
    );
  }
}
