import 'package:flutter/material.dart' hide Theme;
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/views/note/confirm_delete_note_dialog.dart';
import 'package:just_a_note_app/ui/views/note/note_tag_chip.dart';

import '../../../core/theme.dart';

class TrashScreen extends StatelessWidget {
  final NoteViewModel viewModel;

  const TrashScreen({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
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
                        viewModel.emptyTrash();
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

                  return Slidable(
                    key: ValueKey(note.id),
                    endActionPane: ActionPane(
                      motion: const DrawerMotion(),
                      // 2 nút: Khôi phục và Xóa vĩnh viễn
                      extentRatio: 0.5,
                      children: [
                        // 1. Nút Khôi phục
                        CustomSlidableAction(
                          onPressed: (context) {
                            // 1. Giữ sẵn ScaffoldMessenger của App tổng ngay từ đầu (khi nút còn đang mở)
                            final messenger = ScaffoldMessenger.of(context);
                            viewModel.restoreNote(note.id);
                            messenger
                              ..clearSnackBars()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text('Đã khôi phục ghi chú!'),
                                  duration: Duration(seconds: 2),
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
                            // 1. Giữ sẵn ScaffoldMessenger của App tổng ngay từ đầu (khi nút còn đang mở)
                            final messenger = ScaffoldMessenger.of(context);
                            // 2. Mở hộp thoại xác nhận
                            final shouldDelete = await ConfirmDelete.show(
                              context,
                              message: note.title.trim().isNotEmpty
                                  ? 'Bạn có chắc chắn muốn xóa vĩnh viễn ghi chú "${note.title}" không?'
                                  : 'Bạn có chắc chắn muốn xóa vĩnh viễn ghi chú này không?',
                            );
                            if (shouldDelete == true) {
                              viewModel.deleteNotePermanently(note.id);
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
                    child: _TrashNoteCard(
                      note: note,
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

// ----- THẺ GHI CHÚ TRONG THÙNG RÁC -----
class _TrashNoteCard extends StatelessWidget {
  final Note note;
  final VoidCallback onTap;

  const _TrashNoteCard({required this.note, required this.onTap});

  // Tính số ngày còn lại trước khi hết hạn 30 ngày
  int _getRemainingDays(DateTime deletedAt) {
    final daysPassed = DateTime.now().difference(deletedAt).inDays;
    final remaining = 30 - daysPassed;
    return remaining > 0 ? remaining : 1;
  }

  @override
  Widget build(BuildContext context) {
    final title = note.title.trim();
    final content = note.content.trim();
    final hasTitle = title.isNotEmpty;
    final hasContent = content.isNotEmpty;
    final tags = note.tags ?? const [];
    final deletedAt = note.deletedAt ?? DateTime.now();
    final remainingDays = _getRemainingDays(deletedAt);

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: Theme.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Theme.cardRadius),
        side: const BorderSide(color: Theme.borderColor),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: Theme.defaultPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasTitle)
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: Theme.fontSizeNoteTitle,
                    fontWeight: FontWeight.bold,
                    color: Theme.foregroundColor,
                  ),
                ),
              if (hasTitle && hasContent) const SizedBox(height: 4),
              if (hasContent)
                Text(
                  content,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: Theme.fontSizeSmall,
                    height: 1.4,
                    color: hasTitle
                        ? Theme.secondaryTextColor
                        : Theme.foregroundColor,
                  ),
                ),
              const SizedBox(height: 8),
              // Hiển thị thời điểm xóa và số ngày còn lại
              Text(
                'Đã xóa: ${_formatDeletedTime(deletedAt)}  •  Còn $remainingDays ngày',
                style: const TextStyle(
                  fontSize: Theme.fontSizeCaption,
                  color: Theme.hintColor,
                ),
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: tags.map((tag) => NoteTagChip(tag: tag)).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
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

final DateFormat _timeFormat = DateFormat('HH:mm');
final DateFormat _sameYearFormat = DateFormat('dd/MM, HH:mm');
final DateFormat _fullDateFormat = DateFormat('dd/MM/yyyy, HH:mm');

String _formatDeletedTime(DateTime time) {
  final now = DateTime.now();
  final yesterday = now.subtract(const Duration(days: 1));
  if (DateUtils.isSameDay(time, now)) {
    return 'Hôm nay, ${_timeFormat.format(time)}';
  }
  if (DateUtils.isSameDay(time, yesterday)) {
    return 'Hôm qua, ${_timeFormat.format(time)}';
  }
  if (time.year == now.year) {
    return _sameYearFormat.format(time);
  }
  return _fullDateFormat.format(time);
}
