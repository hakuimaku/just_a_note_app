import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:just_a_note_app/core/date_time_ext.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/confirm_delete_note_dialog.dart';
import 'package:just_a_note_app/ui/views/note/note_card.dart';

class TrashScreen extends StatefulWidget {
  final NoteViewModel viewModel;
  final SettingsViewModel settingsViewModel;
  final TodoViewModel? todoViewModel;

  const TrashScreen({
    super.key,
    required this.viewModel,
    required this.settingsViewModel,
    this.todoViewModel,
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
    final semantic = context.semanticColors;

    return ListenableBuilder(
      listenable: Listenable.merge([
        viewModel,
        widget.settingsViewModel,
        if (widget.todoViewModel != null) widget.todoViewModel!,
      ]),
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
              margin: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                0,
              ),
              padding: AppInsets.banner,
              decoration: BoxDecoration(
                color: semantic.subtleSurface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: AppIconSize.sm,
                    color: semantic.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Ghi chú trong thùng rác sẽ tự động xóa vĩnh viễn sau 30 ngày.',
                      style: context.textTheme.bodySmall,
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: semantic.danger,
                    ),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final trashIds =
                          trashNotes.map((n) => n.id).toList();
                      final linkedCount =
                          await widget.todoViewModel?.countTodosByNoteIds(
                            trashIds,
                          ) ??
                          0;
                      if (!context.mounted) return;
                      final deleteResult =
                          await ConfirmDelete.showWithTodoOption(
                            context,
                            message:
                                'Bạn có chắc chắn muốn xóa vĩnh viễn tất cả ghi chú trong thùng rác không?',
                            linkedTodoCount: linkedCount,
                          );
                      if (deleteResult?.confirmed == true) {
                        if (deleteResult!.deleteLinkedTodos) {
                          await widget.todoViewModel?.deleteTodosByNoteIds(
                            trashIds,
                          );
                        }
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
                    child: Text(
                      'Dọn sạch',
                      style: context.textTheme.labelSmall?.copyWith(
                        color: semantic.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: AppInsets.page,
                itemCount: trashNotes.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: AppSpacing.lg),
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
                      extentRatio: 0.5,
                      children: [
                        CustomSlidableAction(
                          onPressed: (context) async {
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
                          backgroundColor: semantic.actionRestore,
                          foregroundColor: semantic.onAction,
                          child: const Icon(
                            Icons.restore_rounded,
                            size: AppIconSize.swipeAction,
                          ),
                        ),
                        CustomSlidableAction(
                          onPressed: (context) async {
                            final messenger = ScaffoldMessenger.of(context);
                            final linkedCount =
                                await widget.todoViewModel?.countTodosByNoteIds([
                                  note.id,
                                ]) ??
                                0;
                            if (!context.mounted) return;
                            final deleteResult =
                                await ConfirmDelete.showWithTodoOption(
                                  context,
                                  message: note.title.trim().isNotEmpty
                                      ? 'Bạn có chắc chắn muốn xóa vĩnh viễn ghi chú "${note.title}" không?'
                                      : 'Bạn có chắc chắn muốn xóa vĩnh viễn ghi chú này không?',
                                  linkedTodoCount: linkedCount,
                                );
                            if (deleteResult?.confirmed == true) {
                              if (deleteResult!.deleteLinkedTodos) {
                                await widget.todoViewModel
                                    ?.deleteTodosByNoteIds([note.id]);
                              }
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
                          backgroundColor: semantic.danger,
                          foregroundColor: semantic.onAction,
                          borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(AppRadius.lg),
                          ),
                          child: const Icon(
                            Icons.delete_forever_rounded,
                            size: AppIconSize.swipeAction,
                          ),
                        ),
                      ],
                    ),
                    child: NoteCard(
                      note: note,
                      maxLines:
                          widget.settingsViewModel.settings.maxPreviewLines,
                      timeText:
                          'Đã xóa: ${deletedAt.toRelativeString()}  •  $remainingText',
                      todoProgress: widget.todoViewModel?.todoProgressForNote(
                        note.id,
                      ),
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

class _EmptyTrashView extends StatelessWidget {
  const _EmptyTrashView();

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.delete_outline_rounded,
            size: AppIconSize.emptyState,
            color: semantic.textMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Thùng rác trống',
            style: context.textTheme.bodyLarge?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Ghi chú đã xóa sẽ lưu tại đây tối đa 30 ngày',
            style: context.textTheme.bodyMedium?.copyWith(
              color: semantic.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
