import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:just_a_note_app/core/date_time_ext.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/core/vietnamese_search.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/ui/app_search_bar.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/note_card.dart';
import 'package:just_a_note_app/ui/views/note/note_editor_screen.dart';
import 'package:just_a_note_app/ui/views/note/note_list_app_bar.dart';
import 'package:just_a_note_app/ui/views/note/note_order_list.dart';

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

    NoteCard buildCard(Note note, bool selected) => NoteCard(
      note: note,
      selected: selected,
      timeText: (note.updatedAt ?? note.createdAt).toRelativeString(),
      todoProgress: todoViewModel?.todoProgressForNote(note.id),
      onTap: () async {
        viewModel.clearSelection();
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
              note: current,
              tagViewModel: tagViewModel,
              settingsViewModel: settingsViewModel,
              todoViewModel: todoViewModel,
              onOpenTodoScreen: onOpenTodoScreen,
            ),
          ),
        );
      },
    );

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
          child: emptyWidget != null
              ? CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: emptyWidget,
                    ),
                  ],
                )
              : NoteOrderList(
                  viewModel: viewModel,
                  notes: notes,
                  allowMove: !hasSearch && selectedTag == null,
                  feedbackBuilder: (note) => buildCard(note, false),
                  cardBuilder: (context, note, selected) => Slidable(
                    key: ValueKey(note.id),
                    endActionPane: ActionPane(
                      motion: const DrawerMotion(),
                      extentRatio: 0.25,
                      children: [
                        CustomSlidableAction(
                          onPressed: (context) =>
                              archiveFromList(context, viewModel, note.id),
                          backgroundColor: semantic.actionArchive,
                          foregroundColor: semantic.onAction,
                          borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(AppRadius.lg),
                          ),
                          child: const Icon(
                            Icons.archive,
                            semanticLabel: 'Lưu trữ',
                            size: AppIconSize.swipeAction,
                          ),
                        ),
                      ],
                    ),
                    child: buildCard(note, selected),
                  ),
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
