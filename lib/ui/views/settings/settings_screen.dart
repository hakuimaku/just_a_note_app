import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/debug/debug_tools_section.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/confirm_delete_note_dialog.dart';
import 'package:just_a_note_app/ui/views/settings/manage_tags_sheet.dart';
import 'package:just_a_note_app/ui/views/settings/settings_dialogs.dart';
import 'package:just_a_note_app/ui/views/settings/settings_widgets.dart';

class SettingsScreen extends StatelessWidget {
  final SettingsViewModel settingsViewModel;
  final NoteViewModel noteViewModel;
  final TagViewModel tagViewModel;
  final TodoViewModel todoViewModel;

  const SettingsScreen({
    super.key,
    required this.settingsViewModel,
    required this.noteViewModel,
    required this.tagViewModel,
    required this.todoViewModel,
  });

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
      ]),
      builder: (context, _) {
        final settings = settingsViewModel.settings;
        final noteCount = noteViewModel.noteCount;
        final archiveCount = noteViewModel.archiveCount;
        final trashCount = noteViewModel.trashCount;
        final tagCount = tagViewModel.tags.length;

        return SingleChildScrollView(
          padding: AppInsets.page,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                          icon: Icons.note_outlined,
                          label: 'Ghi chú',
                          count: noteCount,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: SettingsStatCard(
                          icon: Icons.archive_outlined,
                          label: 'Lưu trữ',
                          count: archiveCount,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: SettingsStatCard(
                          icon: Icons.delete_outline,
                          label: 'Thùng rác',
                          count: trashCount,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: SettingsStatCard(
                          icon: Icons.label_outline,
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
                    secondary: Icon(Icons.help_outline_rounded, color: primary),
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
                    secondary: Icon(Icons.keyboard_outlined, color: primary),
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
                    leading: Icon(Icons.label_outlined, color: primary),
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
