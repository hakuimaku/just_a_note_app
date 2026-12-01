import 'package:flutter/material.dart' hide Theme;
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/views/note/confirm_delete_note_dialog.dart';
import 'package:just_a_note_app/ui/views/note/note_card.dart';

import '../../../core/date_time_ext.dart';
import '../../../core/theme.dart';

class TrashScreen extends StatefulWidget {
  final NoteViewModel viewModel;
  final SettingsViewModel settingsViewModel;

  const TrashScreen({
    super.key,
    required this.viewModel,
    required this.settingsViewModel,
  });

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  @override
  void initState() {
    super.initState();
    // Dọn dẹp các ghi chú đã quá hạn 30 ngày mỗi khi người dùng mở màn hình Thùng rác
    widget.viewModel.purgeExpiredTrashNotes();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;

    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, widget.settingsViewModel]),
      builder: (context, child) {
        final trashNotes = viewModel.trashNotes;

        if (trashNotes.isEmpty) {
          return const _EmptyTrashView();
        }

        return Column(
          children: [
            // Thanh thông báo nhắc tự động xóa sau 30 ngày + nút Dọn sạch
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              color: Theme.borderColor.withValues(alpha: 0.4),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 18,
                    color: Theme.secondaryTextColor,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Ghi chú trong thùng rác sẽ tự động xóa vĩnh viễn sau 30 ngày.',
                      style: TextStyle(
                        fontSize: Theme.fontSizeCaption,
                        color: Theme.secondaryTextColor,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final shouldEmpty = await ConfirmDelete.show(
                        context,
                        message: 'Bạn có chắc chắn muốn xóa vĩnh viễn tất cả ghi chú trong thùng rác không?',
                      );
                      if (shouldEmpty == true) {
                        await viewModel.emptyTrash();
                        if (!messenger.mounted) return;
                        messenger
                          ..clearSnackBars()
                          ..showSnackBar(
                            const SnackBar(
                              content: Text('Đã dọn sạch thùng rác!'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                      }
                    },
                    child: const Text(
                      'Dọn sạch',
                      style: TextStyle(
                        fontSize: Theme.fontSizeCaption,
                        fontWeight: FontWeight.bold,
                        color: Theme.dangerColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Danh sách các ghi chú trong thùng rác
            Expanded(
              child: ListView.separated(
                padding: Theme.defaultPadding,
                itemCount: trashNotes.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final note = trashNotes[index];
                  final deletedAt = note.deletedAt ?? DateTime.now();
                  final remainingDays = deletedAt.remainingTrashDays;
                  final remainingText = remainingDays > 0
                      ? 'Còn $remainingDays ngày'
                      : 'Hết hạn hôm nay';

                  return Slidable(
                    key: ValueKey(note.id),
                    endActionPane: ActionPane(
                      motion: const DrawerMotion(),
                      // 2 nút: Khôi phục và Xóa vĩnh viễn
                      extentRatio: 0.5,
                      children: [
                        // 1. Nút Khôi phục
                        CustomSlidableAction(
                          onPressed: (context) async {
                            // 1. Giữ sẵn ScaffoldMessenger của App tổng ngay từ đầu
                            final messenger = ScaffoldMessenger.of(context);
                            final destination = note.archivedAt != null
                                ? ' về Lưu trữ'
                                : '';
                            await viewModel.restoreNote(note.id);
                            if (!messenger.mounted) return;
                            messenger
                              ..clearSnackBars()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Đã khôi phục ghi chú$destination!',
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                          },
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          child: const Icon(Icons.restore_rounded, size: 32),
                        ),
                        // 2. Nút Xóa vĩnh viễn
                        CustomSlidableAction(
                          onPressed: (context) async {
                            // 1. Giữ sẵn ScaffoldMessenger của App tổng ngay từ đầu
                            final messenger = ScaffoldMessenger.of(context);
                            // 2. Mở hộp thoại xác nhận
                            final shouldDelete = await ConfirmDelete.show(
                              context,
                              message: note.title.trim().isNotEmpty
                                  ? 'Bạn có chắc chắn muốn xóa vĩnh viễn ghi chú "${note.title}" không?'
                                  : 'Bạn có chắc chắn muốn xóa vĩnh viễn ghi chú này không?',
                            );
                            if (shouldDelete == true) {
                              await viewModel.deleteNotePermanently(note.id);
                              if (!messenger.mounted) return;
                              messenger
                                ..clearSnackBars()
                                ..showSnackBar(
                                  const SnackBar(
                                    content: Text('Đã xóa vĩnh viễn ghi chú!'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                            }
                          },
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(12),
                          ),
                          child: const Icon(
                            Icons.delete_forever_rounded,
                            size: 32,
                          ),
                        ),
                      ],
                    ),
                    child: NoteCard(
                      note: note,
                      maxLines: widget.settingsViewModel.settings.maxPreviewLines,
                      timeText:
                          'Đã xóa: ${deletedAt.toRelativeString()}  •  $remainingText',
                      onTap: () {
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Vuốt thẻ sang trái để khôi phục hoặc xóa vĩnh viễn.',
                              ),
                              duration: Duration(seconds: 2),
                            ),
                          );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

// ----- MÀN HÌNH KHI THÙNG RÁC TRỐNG -----
class _EmptyTrashView extends StatelessWidget {
  const _EmptyTrashView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.delete_outline_rounded, size: 64, color: Theme.hintColor),
          SizedBox(height: 12),
          Text(
            'Thùng rác trống',
            style: TextStyle(
              fontSize: Theme.fontSize,
              color: Theme.secondaryTextColor,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Ghi chú đã xóa sẽ lưu tại đây tối đa 30 ngày',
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
