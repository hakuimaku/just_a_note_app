import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import '../../core/theme.dart';

class AddButton extends StatelessWidget {
  final NoteViewModel viewModel;

  const AddButton({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      backgroundColor: Theme.primaryColor,
      onPressed: () {
        // TODO: Tạo screen thêm note
      },
      child: Icon(
        Icons.add,
        color: Theme.backgroundColor,
      ),
    );
  }
}