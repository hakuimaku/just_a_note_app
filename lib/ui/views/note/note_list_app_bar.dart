import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/confirm_delete_note_dialog.dart';
import 'package:just_a_note_app/ui/views/note/note_export_action.dart';
import 'package:just_a_note_app/ui/views/note/note_tag_sheet.dart';

Future<void> archiveFromList(
  BuildContext context,
  NoteViewModel vm,
  String id,
) async {
  final messenger = ScaffoldMessenger.of(context);
  await vm.archiveNote(id);
  if (!messenger.mounted) return;
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: const Text('Đã chuyển ghi chú vào lưu trữ'),
        duration: const Duration(seconds: 3),
        persist: false,
        action: SnackBarAction(
          label: 'Hoàn tác',
          onPressed: () => vm.unarchiveNote(id),
        ),
      ),
    );
}

enum _Action { archive, delete, export }

class NoteListAppBar extends StatefulWidget implements PreferredSizeWidget {
  const NoteListAppBar({
    super.key,
    required this.title,
    required this.viewModel,
    required this.settingsViewModel,
    required this.tagViewModel,
    this.todoViewModel,
  });

  final String title;
  final NoteViewModel viewModel;
  final SettingsViewModel settingsViewModel;
  final TagViewModel tagViewModel;
  final TodoViewModel? todoViewModel;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  State<NoteListAppBar> createState() => _NoteListAppBarState();
}

class _NoteListAppBarState extends State<NoteListAppBar> {
  final _exportAction = NoteExportAction();

  Future<void> _assignTags(Note note) async {
    final tags = await Navigator.push<List<Tag>>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteTagSheet(
          tagViewModel: widget.tagViewModel,
          initialSelectedTags: note.tags ?? const [],
        ),
      ),
    );
    if (!mounted || tags == null) return;
    final vm = widget.viewModel;
    final current = vm.getNoteById(note.id);
    if (current == null || current.archivedAt != null) return;
    vm.clearSelection();
    await vm.updateNote(current.id, current.title, current.content, tags: tags);
  }

  Future<void> _delete(Note note) async {
    final messenger = ScaffoldMessenger.of(context);
    final vm = widget.viewModel;
    final todos = widget.todoViewModel;
    if (widget.settingsViewModel.settings.confirmBeforeDelete) {
      final count = await todos?.countTodosByNoteIds([note.id]) ?? 0;
      if (!mounted) return;
      final result = await ConfirmDelete.showWithTodoOption(
        context,
        title: note.title,
        linkedTodoCount: count,
      );
      if (result == null || !result.confirmed) return;
      if (result.deleteLinkedTodos) {
        await todos?.deleteTodosByNoteIds([note.id]);
      }
    }
    await vm.moveToTrash(note.id);
    if (!messenger.mounted) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: const Text('Đã chuyển ghi chú vào thùng rác'),
          duration: const Duration(seconds: 3),
          persist: false,
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () => vm.restoreNote(note.id),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final note = vm.selectedNote;
        if (note == null) return AppBar(title: Text(widget.title));
        return AppBar(
          leading: IconButton(
            tooltip: 'Bỏ chọn',
            icon: const Icon(Icons.close),
            onPressed: vm.clearSelection,
          ),
          title: Text(
            note.title.trim().isEmpty ? 'Ghi chú không tiêu đề' : note.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: note.isPinned ? 'Bỏ ghim ghi chú' : 'Ghim ghi chú',
              icon: Icon(
                note.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
              ),
              onPressed: () => vm.togglePinNote(note.id),
            ),
            IconButton(
              tooltip: 'Gán nhãn',
              icon: const Icon(Icons.label_outline),
              onPressed: () => _assignTags(note),
            ),
            PopupMenuButton<_Action>(
              tooltip: 'Thêm thao tác',
              icon: const Icon(Icons.more_vert),
              itemBuilder: (_) => const [
                PopupMenuItem(value: _Action.archive, child: Text('Lưu trữ')),
                PopupMenuItem(value: _Action.delete, child: Text('Xoá')),
                PopupMenuItem(value: _Action.export, child: Text('Xuất')),
              ],
              onSelected: (action) {
                switch (action) {
                  case _Action.archive:
                    archiveFromList(context, vm, note.id);
                  case _Action.delete:
                    _delete(note);
                  case _Action.export:
                    _exportAction.export(
                      context,
                      title: note.title,
                      content: note.content,
                      settings: widget.settingsViewModel.settings,
                      theme: AppTheme.forNoteScheme(
                        Theme.of(context),
                        AppColors.noteSchemeOf(note.backgroundColor),
                      ),
                    );
                }
              },
            ),
          ],
        );
      },
    );
  }
}
