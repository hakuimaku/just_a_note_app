import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/confirm_delete_note_dialog.dart';
import 'package:just_a_note_app/ui/views/settings/manage_tags_sheet.dart';
import 'package:just_a_note_app/ui/views/settings/settings_dialogs.dart';
import 'package:just_a_note_app/ui/views/settings/settings_widgets.dart';

import '../../../core/theme.dart';

class SettingsScreen extends StatelessWidget {
  final SettingsViewModel settingsViewModel;
  final NoteViewModel noteViewModel;
  final TagViewModel tagViewModel;

  const SettingsScreen({
    super.key,
    required this.settingsViewModel,
    required this.noteViewModel,
    required this.tagViewModel,
  });

  @override
  Widget build(BuildContext context) {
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
          padding: Theme.defaultPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ----- 1. THỐNG KÊ DỮ LIỆU CỤC BỘ -----
              const SettingsSectionHeader(title: 'Tổng quan lưu trữ cục bộ'),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, constraints) {
                  // Chia 2 cột đều nhau, tự xuống dòng linh hoạt nếu sau này thêm thẻ To-do
                  final cardWidth = (constraints.maxWidth - 8) / 2;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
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
              const SizedBox(height: 20),

              // ----- 2. HIỂN THỊ & SẮP XẾP -----
              const SettingsSectionHeader(title: 'Hiển thị & Sắp xếp'),
              const SizedBox(height: 8),
              SettingsGroupCard(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.sort_rounded,
                      color: Theme.primaryColor,
                    ),
                    title: const Text(
                      'Sắp xếp ghi chú theo',
                      style: TextStyle(fontSize: Theme.fontSize),
                    ),
                    subtitle: Text(
                      settings.sortOrder.label,
                      style: const TextStyle(
                        fontSize: Theme.fontSizeCaption,
                        color: Theme.secondaryTextColor,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Theme.hintColor,
                    ),
                    onTap: () => SettingsDialogs.showSortOrderDialog(
                      context,
                      settingsViewModel,
                    ),
                  ),
                  const Divider(height: 1, color: Theme.borderColor),
                  ListTile(
                    leading: const Icon(
                      Icons.wrap_text_rounded,
                      color: Theme.primaryColor,
                    ),
                    title: const Text(
                      'Số dòng xem trước trên thẻ',
                      style: TextStyle(fontSize: Theme.fontSize),
                    ),
                    subtitle: Text(
                      'Tối đa ${settings.maxPreviewLines} dòng nội dung',
                      style: const TextStyle(
                        fontSize: Theme.fontSizeCaption,
                        color: Theme.secondaryTextColor,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Theme.hintColor,
                    ),
                    onTap: () => SettingsDialogs.showPreviewLinesDialog(
                      context,
                      settingsViewModel,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ----- 3. THAO TÁC GHI CHÚ -----
              const SettingsSectionHeader(title: 'Thao tác Ghi chú'),
              const SizedBox(height: 8),
              SettingsGroupCard(
                children: [
                  SwitchListTile(
                    activeTrackColor: Theme.primaryColor,
                    secondary: const Icon(
                      Icons.help_outline_rounded,
                      color: Theme.primaryColor,
                    ),
                    title: const Text(
                      'Hỏi xác nhận trước khi xóa',
                      style: TextStyle(fontSize: Theme.fontSize),
                    ),
                    subtitle: const Text(
                      'Hiện hộp thoại xác nhận khi chuyển ghi chú vào Thùng rác',
                      style: TextStyle(
                        fontSize: Theme.fontSizeCaption,
                        color: Theme.secondaryTextColor,
                      ),
                    ),
                    value: settings.confirmBeforeDelete,
                    onChanged: settingsViewModel.setConfirmBeforeDelete,
                  ),
                  const Divider(height: 1, color: Theme.borderColor),
                  SwitchListTile(
                    activeTrackColor: Theme.primaryColor,
                    secondary: const Icon(
                      Icons.keyboard_outlined,
                      color: Theme.primaryColor,
                    ),
                    title: const Text(
                      'Tự bật bàn phím khi mở ghi chú cũ',
                      style: TextStyle(fontSize: Theme.fontSize),
                    ),
                    subtitle: const Text(
                      'Khi tắt, mở ghi chú cũ sẽ ở chế độ đọc trước',
                      style: TextStyle(
                        fontSize: Theme.fontSizeCaption,
                        color: Theme.secondaryTextColor,
                      ),
                    ),
                    value: settings.autoFocusOnEdit,
                    onChanged: settingsViewModel.setAutoFocusOnEdit,
                  ),
                  const Divider(height: 1, color: Theme.borderColor),
                  SwitchListTile(
                    activeTrackColor: Theme.primaryColor,
                    secondary: const Icon(
                      Icons.text_fields_rounded,
                      color: Theme.primaryColor,
                    ),
                    title: const Text(
                      'Hiển thị bộ đếm số ký tự',
                      style: TextStyle(fontSize: Theme.fontSize),
                    ),
                    subtitle: const Text(
                      'Hiện tổng số ký tự nội dung trong màn hình soạn thảo',
                      style: TextStyle(
                        fontSize: Theme.fontSizeCaption,
                        color: Theme.secondaryTextColor,
                      ),
                    ),
                    value: settings.showCharacterCount,
                    onChanged: settingsViewModel.setShowCharacterCount,
                  ),
                  // TODO: Hiển thị cài đặt moveCheckedToBottom khi hoàn thiện màn hình To-do
                ],
              ),
              const SizedBox(height: 20),

              // ----- 4. QUẢN LÝ NHÃN & DỮ LIỆU -----
              const SettingsSectionHeader(title: 'Quản lý Nhãn & Dữ liệu'),
              const SizedBox(height: 8),
              SettingsGroupCard(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.label_outlined,
                      color: Theme.primaryColor,
                    ),
                    title: const Text(
                      'Quản lý và xóa nhãn dán',
                      style: TextStyle(fontSize: Theme.fontSize),
                    ),
                    subtitle: Text(
                      'Đang có $tagCount nhãn',
                      style: const TextStyle(
                        fontSize: Theme.fontSizeCaption,
                        color: Theme.secondaryTextColor,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Theme.hintColor,
                    ),
                    onTap: () => ManageTagsSheet.show(context, tagViewModel),
                  ),
                  const Divider(height: 1, color: Theme.borderColor),
                  ListTile(
                    leading: const Icon(
                      Icons.restart_alt_rounded,
                      color: Theme.dangerColor,
                    ),
                    title: const Text(
                      'Đặt lại toàn bộ dữ liệu ứng dụng',
                      style: TextStyle(
                        fontSize: Theme.fontSize,
                        color: Theme.dangerColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: const Text(
                      'Xóa vĩnh viễn tất cả ghi chú, nhãn và khôi phục cài đặt gốc',
                      style: TextStyle(
                        fontSize: Theme.fontSizeCaption,
                        color: Theme.secondaryTextColor,
                      ),
                    ),
                    onTap: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final shouldReset = await ConfirmDelete.show(
                        context,
                        message: 'Bạn có chắc chắn muốn xóa toàn bộ dữ liệu (Ghi chú, Lưu trữ, Thùng rác, Nhãn) và khôi phục cài đặt mặc định không?',
                      );
                      if (shouldReset == true) {
                        Future<void> reloadAll() async {
                          await noteViewModel.loadNotes();
                          await tagViewModel.loadTags();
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
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}
