import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';

import '../../core/theme.dart';

class ListNoteWidget extends StatelessWidget {
  final NoteViewModel viewModel;

  const ListNoteWidget({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, child) {
        final notes = viewModel.notes;

        if (notes.isEmpty) {
          return const Center(child: Text("Chưa có ghi chú nào"));
        }

        return ListView.separated(
          padding: Theme.defaultPadding,
          itemCount: notes.length,

          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            // Chừng nào dùng mới mở, biến không dùng làm github workflow fail
            // final note = notes[index];
            return Card(
              elevation: 2,
              child: ListTile(
                // Design list item các note ở đây
              ),
            );
          },
        );
      },
    );
  }
}
