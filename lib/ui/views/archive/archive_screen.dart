import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:just_a_note_app/core/date_time_ext.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/confirm_delete_note_dialog.dart';
import 'package:just_a_note_app/ui/views/note/note_card.dart';
import 'package:just_a_note_app/ui/views/note/note_editor_screen.dart';

class ArchiveScreen extends StatelessWidget {
  final NoteViewModel viewModel;
  final TagViewModel tagViewModel;
  final SettingsViewModel settingsViewModel;
  final TodoViewModel? todoViewModel;
  final void Function(Todo? todo)? onOpenTodoScreen;

  const ArchiveScreen({
    super.key,
    required this.viewModel,
    required this.tagViewModel,
    required this.settingsViewModel,
    this.todoViewModel,
    this.onOpenTodoScreen,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;

    return ListenableBuilder(
      listenable: Listenable.merge([
        viewModel,
        settingsViewModel,
        ?todoViewModel,
      ]),
      builder: (context, child) {
        final archiveNotes = viewModel.archiveNotes;

        if (archiveNotes.isEmpty) {
          return const _EmptyArchiveView();
        }

        return ListView.separated(
          padding: AppInsets.page,
          itemCount: archiveNotes.length,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.lg),
          itemBuilder: (context, index) {
            final note = archiveNotes[index];

            return Slidable(
              key: ValueKey(note.id),
              endActionPane: ActionPane(
                motion: const DrawerMotion(),
                extentRatio: 0.5,
                children: [
                  CustomSlidableAction(
                    onPressed: (context) async {
                      final messenger = ScaffoldMessenger.of(context);
                      await viewModel.unarchiveNote(note.id);
                      if (!messenger.mounted) return;
                      messenger
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            content: const Text('Đã bỏ lưu trữ ghi chú'),
                            duration: const Duration(seconds: 3),
                            persist: false,
                            action: SnackBarAction(
                              label: 'Hoàn tác',
                              onPressed: () {
                                viewModel.archiveNote(note.id);
                              },
                            ),
                          ),
                        );
                    },
                    backgroundColor: semantic.actionRestore,
                    foregroundColor: semantic.onAction,
                    child: const Icon(
                      Icons.unarchive,
                      size: AppIconSize.swipeAction,
                    ),
                  ),
                  CustomSlidableAction(
                    onPressed: (context) async {
                      final messenger = ScaffoldMessenger.of(context);
                      ConfirmDeleteResult? deleteResult;
                      if (settingsViewModel.settings.confirmBeforeDelete) {
                        final linkedCount =
                            await todoViewModel?.countTodosByNoteIds([
                              note.id,
                            ]) ??
                            0;
                        if (!context.mounted) return;
                        deleteResult = await ConfirmDelete.showWithTodoOption(
                          context,
                          title: note.title,
                          linkedTodoCount: linkedCount,
                        );
                      } else {
                        deleteResult = const ConfirmDeleteResult(
                          confirmed: true,
                        );
                      }
                      if (deleteResult?.confirmed == true) {
                        if (deleteResult!.deleteLinkedTodos) {
                          await todoViewModel?.deleteTodosByNoteIds([note.id]);
                        }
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
                              persist: false,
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
                    backgroundColor: semantic.danger,
                    foregroundColor: semantic.onAction,
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(AppRadius.lg),
                    ),
                    child: const Icon(
                      Icons.delete_rounded,
                      size: AppIconSize.swipeAction,
                    ),
                  ),
                ],
              ),
              child: NoteCard(
                note: note,
                timeText: (note.updatedAt ?? note.createdAt).toRelativeString(),
                todoProgress: todoViewModel?.todoProgressForNote(note.id),
                onTap: () async {
                  final current = await viewModel.noteForEditor(note.id);
                  if (!context.mounted ||
                      current == null ||
                      ModalRoute.of(context)?.isCurrent != true) {
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => NoteEditorScreen(
                        viewModel: viewModel,
                        tagViewModel: tagViewModel,
                        settingsViewModel: settingsViewModel,
                        todoViewModel: todoViewModel,
                        onOpenTodoScreen: onOpenTodoScreen,
                        note: current,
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

class _EmptyArchiveView extends StatelessWidget {
  const _EmptyArchiveView();

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.archive,
            size: AppIconSize.emptyState,
            color: semantic.textMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Chưa có ghi chú lưu trữ',
            style: context.textTheme.bodyLarge?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Vuốt ghi chú sang trái để chuyển vào lưu trữ',
            style: context.textTheme.bodyMedium?.copyWith(
              color: semantic.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
