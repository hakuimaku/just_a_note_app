import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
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

class ListNoteWidget extends StatelessWidget {
  static const int _gridMaxPreviewLines = 9;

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

  Widget _buildNoteGridItem(BuildContext context, Note note) {
    final semantic = context.semanticColors;

    return Dismissible(
      key: ValueKey('note-${note.id}'),
      direction: DismissDirection.horizontal,
      background: _ArchiveSwipeBackground(
        alignment: Alignment.centerLeft,
        backgroundColor: semantic.actionArchive,
        foregroundColor: semantic.onAction,
      ),
      secondaryBackground: _ArchiveSwipeBackground(
        alignment: Alignment.centerRight,
        backgroundColor: semantic.actionArchive,
        foregroundColor: semantic.onAction,
      ),
      onDismissed: (_) {
        HapticFeedback.mediumImpact();
        final messenger = ScaffoldMessenger.of(context);
        final wasPinned = note.isPinned;
        viewModel.archiveNote(note.id);
        if (!messenger.mounted) return;
        messenger
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(
                wasPinned
                    ? 'Đã lưu trữ và bỏ ghim ghi chú'
                    : 'Đã chuyển ghi chú vào lưu trữ',
              ),
              duration: const Duration(seconds: 3),
              persist: false,
              action: SnackBarAction(
                label: 'Hoàn tác',
                onPressed: () {
                  viewModel.unarchiveNote(note.id, restorePinned: wasPinned);
                },
              ),
            ),
          );
      },
      child: NoteCard(
        note: note,
        isGrid: true,
        maxLines: _gridMaxPreviewLines,
        timeText: (note.updatedAt ?? note.createdAt).toRelativeString(),
        todoProgress: todoViewModel?.todoProgressForNote(note.id),
        onTogglePin: () {
          HapticFeedback.lightImpact();
          final messenger = ScaffoldMessenger.of(context);
          final willPin = !note.isPinned;
          viewModel.togglePinNote(note.id);
          if (!messenger.mounted) return;
          messenger
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  willPin ? 'Đã ghim ghi chú' : 'Đã bỏ ghim ghi chú',
                ),
                duration: const Duration(seconds: 2),
                persist: false,
                action: SnackBarAction(
                  label: 'Hoàn tác',
                  onPressed: () {
                    viewModel.togglePinNote(note.id);
                  },
                ),
              ),
            );
        },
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
  }

  SliverPadding _buildNoteGridSliver(
    BuildContext context,
    List<Note> items, {
    required EdgeInsets padding,
  }) {
    // Dùng StaggeredGrid.count + StaggeredGridTile.fit (RenderBox) thay cho
    // SliverMasonryGrid/MasonryGridView vì RenderSliverMasonryGrid 0.7.0 có bug
    // scrollOffsetCorrection khi cuộn qua sliver và cache sai cột khi item đổi
    // chiều cao hoặc đổi vị trí (vd: thêm ảnh vào ghi chú).
    return SliverPadding(
      padding: padding,
      sliver: SliverToBoxAdapter(
        child: StaggeredGrid.count(
          crossAxisCount: 2,
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          children: [
            for (final note in items)
              StaggeredGridTile.fit(
                key: ValueKey('tile-${note.id}'),
                crossAxisCellCount: 1,
                child: _buildNoteGridItem(context, note),
              ),
          ],
        ),
      ),
    );
  }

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

        final pinnedNotes = notes.where((n) => n.isPinned).toList();
        final otherNotes = notes.where((n) => !n.isPinned).toList();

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

        final horizontalPadding = AppInsets.listWithFab.left;
        final topPadding = AppInsets.listWithFab.top;
        final fabBottomPadding = AppInsets.listWithFab.bottom;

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
              else if (pinnedNotes.isNotEmpty) ...[
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    topPadding,
                    horizontalPadding,
                    AppSpacing.md,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _SectionHeader(
                      title: 'Đã ghim',
                      count: pinnedNotes.length,
                      icon: Icons.push_pin_rounded,
                    ),
                  ),
                ),
                _buildNoteGridSliver(
                  context,
                  pinnedNotes,
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    0,
                    horizontalPadding,
                    otherNotes.isEmpty ? fabBottomPadding : AppSpacing.xxl,
                  ),
                ),
                if (otherNotes.isNotEmpty) ...[
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      0,
                      horizontalPadding,
                      AppSpacing.md,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _SectionHeader(
                        title: 'Khác',
                        count: otherNotes.length,
                      ),
                    ),
                  ),
                  _buildNoteGridSliver(
                    context,
                    otherNotes,
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      0,
                      horizontalPadding,
                      fabBottomPadding,
                    ),
                  ),
                ],
              ] else
                _buildNoteGridSliver(
                  context,
                  otherNotes,
                  padding: AppInsets.listWithFab,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final IconData? icon;

  const _SectionHeader({
    required this.title,
    required this.count,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;

    return Row(
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            size: 14,
            color: semantic.textSecondary,
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
        Text(
          title.toUpperCase(),
          style: context.textTheme.labelSmall?.copyWith(
            fontSize: AppTypography.caption,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: semantic.textSecondary,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          '($count)',
          style: context.textTheme.labelSmall?.copyWith(
            fontSize: AppTypography.caption,
            color: semantic.textMuted,
          ),
        ),
      ],
    );
  }
}

class _ArchiveSwipeBackground extends StatelessWidget {
  final Alignment alignment;
  final Color backgroundColor;
  final Color foregroundColor;

  const _ArchiveSwipeBackground({
    required this.alignment,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      alignment: alignment,
      child: Icon(
        Icons.archive_rounded,
        size: AppIconSize.swipeAction,
        color: foregroundColor,
      ),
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
