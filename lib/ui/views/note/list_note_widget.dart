import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:just_a_note_app/core/date_time_ext.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/core/vietnamese_search.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/ui/app_search_bar.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/confirm_delete_note_dialog.dart';
import 'package:just_a_note_app/ui/views/note/note_card.dart';
import 'package:just_a_note_app/ui/views/note/note_editor_screen.dart';

class ListNoteWidget extends StatelessWidget {
  final NoteViewModel viewModel;
  final TagViewModel tagViewModel;
  final SettingsViewModel settingsViewModel;
  final TodoViewModel? todoViewModel;
  final void Function(Todo? todo)? onOpenTodoScreen;
  final Tag? selectedTag;
  final String searchQuery;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onClearSearch;

  const ListNoteWidget({
    super.key,
    required this.viewModel,
    required this.tagViewModel,
    required this.settingsViewModel,
    this.todoViewModel,
    this.onOpenTodoScreen,
    required this.selectedTag,
    this.searchQuery = '',
    this.onSearchChanged,
    this.onClearSearch,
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
        // Lọc ra các ghi chú có tag được chọn (nếu có) và khớp từ khóa tìm kiếm tiếng Việt
        final allNotes = viewModel.notes;
        final hasSearch = searchQuery.trim().isNotEmpty;
        final notes = allNotes.where((n) {
          final matchesTag =
              selectedTag == null ||
              (n.tags?.any((t) => t.id == selectedTag!.id) ?? false);
          if (!matchesTag) return false;
          if (!hasSearch) return true;
          return matchesVietnameseQuery(n.title, searchQuery);
        }).toList();

        final searchHint = selectedTag != null
            ? 'Tìm trong ${selectedTag!.name}'
            : 'Tìm kiếm ghi chú';

        final Widget? emptyWidget;
        if (notes.isEmpty) {
          if (hasSearch) {
            emptyWidget = Center(
              child: Padding(
                padding: AppInsets.page,
                child: Text(
                  'Không tìm thấy ghi chú nào cho "${searchQuery.trim()}"',
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
              ),
            );
          } else {
            emptyWidget = selectedTag == null
                ? const _EmptyView()
                : Center(
                    child: Padding(
                      padding: AppInsets.page,
                      child: Text(
                        'Không có ghi chú nào cho nhãn "${selectedTag!.name}"',
                        textAlign: TextAlign.center,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: semantic.textSecondary,
                        ),
                      ),
                    ),
                  );
          }
        } else {
          emptyWidget = null;
        }

        return PullToSearchContainer(
          key: ValueKey(selectedTag?.id),
          enabled: onSearchChanged != null,
          query: searchQuery,
          hintText: searchHint,
          onChanged: onSearchChanged,
          onClear: onClearSearch,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (emptyWidget != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: emptyWidget,
                )
              else
                SliverPadding(
                  padding: AppInsets.listWithFab,
                  sliver: SliverList.separated(
                  itemCount: notes.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppSpacing.lg),
                  itemBuilder: (context, index) {
                    final note = notes[index];

            // key giúp Flutter nhận đúng item khi thêm/xóa (quan trọng khi có animation)
            return Slidable(
              key: ValueKey(note.id),
              endActionPane: ActionPane(
                motion: const DrawerMotion(),
                // Khoảng trống sau khi kéo đủ chứa 2 button
                extentRatio: 0.5,
                children: [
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
                            persist: false,
                            action: SnackBarAction(
                              label: 'Hoàn tác',
                              onPressed: () {
                                viewModel.unarchiveNote(note.id);
                              },
                            ),
                          ),
                        );
                    },
                    backgroundColor: semantic.actionArchive,
                    foregroundColor: semantic.onAction,
                    child: const Icon(
                      Icons.archive,
                      size: AppIconSize.swipeAction,
                    ),
                  ),
                  CustomSlidableAction(
                    onPressed: (context) async {
                      // 1. Giữ sẵn ScaffoldMessenger của App tổng ngay từ đầu (khi nút còn đang mở)
                      final messenger = ScaffoldMessenger.of(context);
                      // 2. Mở hộp thoại xác nhận (nếu người dùng đang bật cài đặt hỏi trước khi xóa)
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
                maxLines: settingsViewModel.settings.maxPreviewLines,
                timeText: (note.updatedAt ?? note.createdAt).toRelativeString(),
                todoProgress: todoViewModel?.todoProgressForNote(note.id),
                onTogglePin: () => viewModel.togglePinNote(note.id),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => NoteEditorScreen(
                        viewModel: viewModel,
                        note: note,
                        tagViewModel: tagViewModel,
                        settingsViewModel: settingsViewModel,
                        todoViewModel: todoViewModel,
                        onOpenTodoScreen: onOpenTodoScreen,
                      ),
                    ),
                  );
                },
              ),
            );
          },
                ),
              ),
          ],
        ),
      );
      },
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.note_alt,
            size: AppIconSize.emptyState,
            color: semantic.textMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Chưa có ghi chú nào',
            style: context.textTheme.bodyLarge?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Bấm + để tạo ghi chú đầu tiên',
            style: context.textTheme.bodyMedium?.copyWith(
              color: semantic.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
