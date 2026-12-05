import 'package:flutter/material.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/list_note_widget.dart';

class NoteScreen extends StatelessWidget {
  final NoteViewModel viewModel;
  final TagViewModel tagViewModel;
  final SettingsViewModel settingsViewModel;
  final TodoViewModel? todoViewModel;
  final void Function(Todo? todo)? onOpenTodoScreen;
  final Tag? selectedTag;
  final String searchQuery;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onClearSearch;

  const NoteScreen({
    super.key,
    required this.viewModel,
    required this.tagViewModel,
    required this.settingsViewModel,
    this.todoViewModel,
    this.onOpenTodoScreen,
    this.selectedTag,
    this.searchQuery = '',
    this.onSearchChanged,
    this.onClearSearch,
  });

  @override
  Widget build(BuildContext context) {
    return ListNoteWidget(
      viewModel: viewModel,
      tagViewModel: tagViewModel,
      settingsViewModel: settingsViewModel,
      todoViewModel: todoViewModel,
      onOpenTodoScreen: onOpenTodoScreen,
      selectedTag: selectedTag,
      searchQuery: searchQuery,
      onSearchChanged: onSearchChanged,
      onClearSearch: onClearSearch,
    );
  }
}
