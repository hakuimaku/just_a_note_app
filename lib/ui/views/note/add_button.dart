import 'package:flutter/material.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/note_editor_screen.dart';

class AddButton extends StatelessWidget {
  final NoteViewModel viewModel;
  final TagViewModel tagViewModel;
  final SettingsViewModel settingsViewModel;
  final TodoViewModel? todoViewModel;
  final void Function(Todo? todo)? onOpenTodoScreen;

  const AddButton({
    super.key,
    required this.viewModel,
    required this.tagViewModel,
    required this.settingsViewModel,
    this.todoViewModel,
    this.onOpenTodoScreen,
  });

  @override
  Widget build(BuildContext context) {
    // Màu nền, màu icon và bo góc kế thừa từ `floatingActionButtonTheme` trong AppTheme.
    return FloatingActionButton(
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => NoteEditorScreen(
              viewModel: viewModel,
              tagViewModel: tagViewModel,
              settingsViewModel: settingsViewModel,
              todoViewModel: todoViewModel,
              onOpenTodoScreen: onOpenTodoScreen,
            ),
          ),
        );
      },
      child: const Icon(Icons.add),
    );
  }
}
