import 'package:flutter/material.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/views/note/list_note_widget.dart';

class NoteScreen extends StatelessWidget {
  final NoteViewModel viewModel;

  const NoteScreen({
    super.key,
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    return ListNoteWidget(viewModel: viewModel);
  }
}

