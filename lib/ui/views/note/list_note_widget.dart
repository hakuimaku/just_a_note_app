import 'package:flutter/material.dart' hide Theme;
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:intl/intl.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/note_tag_chip.dart';

import 'confirm_delete_note_dialog.dart';
import '../../../core/theme.dart';
import 'note_editor_screen.dart';

class ListNoteWidget extends StatelessWidget {
  final NoteViewModel viewModel;
  final TagViewModel tagViewModel;
  final Tag? selectedTag;

  const ListNoteWidget({
    super.key,
    required this.viewModel,
    required this.tagViewModel,
    required this.selectedTag,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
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
                    onPressed: (context) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Đã lưu ${note.title} vào tệp')),
                      );
                    },
                    backgroundColor: Colors.indigo.shade400,
                    foregroundColor: Colors.white,

                    child: const Icon(Icons.folder_open_outlined, size: 32),
                  ),
                  CustomSlidableAction(
                    onPressed: (context) async {
                      // 1. Giữ sẵn ScaffoldMessenger của App tổng ngay từ đầu (khi nút còn đang mở)
                      final messenger = ScaffoldMessenger.of(context);
                      // 2. Mở hộp thoại xác nhận
                      final shouldDelete = await ConfirmDelete.show(
                        context,
                        title: note.title,
                      );
                      if (shouldDelete == true) {
                        viewModel.moveToTrash(note.id);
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
              child: _NoteCard(
                note: note,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => NoteEditorScreen(
                        viewModel: viewModel,
                        note: note,
                        tagViewModel: tagViewModel,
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

// ----- MỘT THẺ GHI CHÚ -----
// Để private (dấu _) vì chỉ dùng trong file này.
// Khi nào file dài quá thì tách ra note_card.dart.
class _NoteCard extends StatelessWidget {
  final Note note;
  // Sự kiện khi bấm vào thẻ ghi chú để mở màn hình xem/sửa
  final VoidCallback onTap;

  const _NoteCard({required this.note, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final title = note.title.trim();
    final content = note.content.trim();
    final hasTitle = title.isNotEmpty;
    final hasContent = content.isNotEmpty;
    final tags = note.tags ?? const [];

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero, // Khoảng cách đã có separatorBuilder lo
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
            crossAxisAlignment: CrossAxisAlignment.stretch, // Canh trái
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
                    // Không có tiêu đề thì nội dung đóng vai trò tiêu đề -> màu đậm
                    color: hasTitle
                        ? Theme.secondaryTextColor
                        : Theme.foregroundColor,
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                _formatTime(note.updatedAt ?? note.createdAt),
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

// Khởi tạo sẵn 1 lần bên ngoài hàm để tối ưu hiệu năng khi cuộn ListView
final DateFormat _timeFormat = DateFormat('HH:mm');
final DateFormat _sameYearFormat = DateFormat('dd/MM, HH:mm');
final DateFormat _fullDateFormat = DateFormat('dd/MM/yyyy, HH:mm');
// ----- ĐỊNH DẠNG THỜI GIAN -----
String _formatTime(DateTime time) {
  final now = DateTime.now();
  final yesterday = now.subtract(const Duration(days: 1));
  // 1. Trong hôm nay -> "Hôm nay, 21:30"
  if (DateUtils.isSameDay(time, now)) {
    return 'Hôm nay, ${_timeFormat.format(time)}';
  }
  // 2. Hôm qua -> "Hôm qua, 18:05"
  if (DateUtils.isSameDay(time, yesterday)) {
    return 'Hôm qua, ${_timeFormat.format(time)}';
  }
  // 3. Cùng năm nay -> "05/11, 09:15" (bỏ năm cho gọn giống Google Keep)
  if (time.year == now.year) {
    return _sameYearFormat.format(time);
  }
  // 4. Khác năm -> "05/11/2025"
  return _fullDateFormat.format(time);
}
