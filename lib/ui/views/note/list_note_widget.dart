import 'package:flutter/material.dart' hide Theme;
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/views/note/note_card.dart';

import '../../../core/date_time_ext.dart';

import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';

import 'confirm_delete_note_dialog.dart';
import '../../../core/theme.dart';
import 'note_editor_screen.dart';

class ListNoteWidget extends StatelessWidget {
  final NoteViewModel viewModel;
  final TagViewModel tagViewModel;
  final SettingsViewModel settingsViewModel;
  final Tag? selectedTag;

  const ListNoteWidget({
    super.key,
    required this.viewModel,
    required this.tagViewModel,
    required this.settingsViewModel,
    required this.selectedTag,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, settingsViewModel]),
      builder: (context, child) {
        // Lọc ra các ghi chú có tag được chọn (nếu có)
        final allNotes = viewModel.notes;
        final notes = selectedTag == null
            ? allNotes
            : allNotes
                  .where(
                    (n) => n.tags?.any((t) => t.id == selectedTag!.id) ?? false,
                  )
                  .toList();

        if (notes.isEmpty) {
          return selectedTag == null
              ? const _EmptyView()
              : Center(
                  child: Text(
                    'Không có ghi chú nào cho nhãn "${selectedTag!.name}"',
                  ),
                );
        }

        return ListView.separated(
          padding: Theme.listPadding,
          itemCount: notes.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final note = notes[index];

            // key giúp Flutter nhận đúng item khi thêm/xóa (quan trọng khi có animation)
            return Slidable(
              key: ValueKey(note.id),

              // endActionPane là vuốt từ phải qua trái còn startActionPane là ngược lại
              endActionPane: ActionPane(
                motion: const DrawerMotion(),

                // Khoảng trống sau khi kéo đủ chứa 3 button
                extentRatio: 0.75,

                // Các button khi kéo sang bên
                children: [
                  CustomSlidableAction(
                    onPressed: (context) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Chia sẻ ${note.title} thành công'),
                        ),
                      );
                    },
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    child: const Icon(Icons.ios_share_rounded, size: 32),
                  ),
                  CustomSlidableAction(
                    onPressed: (context) async {
                      final messenger = ScaffoldMessenger.of(context);
                      await viewModel.archiveNote(note.id);
                      if (!messenger.mounted) return;
                      messenger
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            content: const Text(
                              'Đã chuyển ghi chú vào lưu trữ',
                            ),
                            duration: const Duration(seconds: 3),
                            action: SnackBarAction(
                              label: 'Hoàn tác',
                              onPressed: () {
                                viewModel.unarchiveNote(note.id);
                              },
                            ),
                          ),
                        );
                    },
                    backgroundColor: Colors.indigo.shade400,
                    foregroundColor: Colors.white,
                    child: const Icon(Icons.archive_outlined, size: 32),
                  ),
                  CustomSlidableAction(
                    onPressed: (context) async {
                      // 1. Giữ sẵn ScaffoldMessenger của App tổng ngay từ đầu (khi nút còn đang mở)
                      final messenger = ScaffoldMessenger.of(context);
                      // 2. Mở hộp thoại xác nhận (nếu người dùng đang bật cài đặt hỏi trước khi xóa)
                      final shouldDelete =
                          settingsViewModel.settings.confirmBeforeDelete
                          ? await ConfirmDelete.show(context, title: note.title)
                          : true;
                      if (shouldDelete == true) {
                        await viewModel.moveToTrash(note.id);
                        if (!messenger.mounted) return;
                        messenger
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              content: const Text(
                                'Đã chuyển ghi chú vào thùng rác',
                              ),
                              duration: const Duration(seconds: 3),
                              action: SnackBarAction(
                                label: 'Hoàn tác',
                                onPressed: () {
                                  viewModel.restoreNote(note.id);
                                },
                              ),
                            ),
                          );
                      }
                    },
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(12),
                    ),
                    // Giữ icon thùng rác viền mỏng
                    child: const Icon(Icons.delete_outline_rounded, size: 32),
                  ),
                ],
              ),
              child: NoteCard(
                note: note,
                maxLines: settingsViewModel.settings.maxPreviewLines,
                timeText: (note.updatedAt ?? note.createdAt).toRelativeString(),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => NoteEditorScreen(
                        viewModel: viewModel,
                        note: note,
                        tagViewModel: tagViewModel,
                        settingsViewModel: settingsViewModel,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}

// ----- MÀN HÌNH KHI CHƯA CÓ GHI CHÚ -----
class _EmptyView extends StatelessWidget {
  const _EmptyView();
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize:
            MainAxisSize.min, // Column chỉ cao vừa nội dung -> nằm giữa
        children: [
          Icon(Icons.note_alt_outlined, size: 64, color: Theme.hintColor),
          SizedBox(height: 12),
          Text(
            'Chưa có ghi chú nào',
            style: TextStyle(
              fontSize: Theme.fontSize,
              color: Theme.secondaryTextColor,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Bấm + để tạo ghi chú đầu tiên',
            style: TextStyle(
              fontSize: Theme.fontSizeSmall,
              color: Theme.hintColor,
            ),
          ),
        ],
      ),
    );
  }
}
