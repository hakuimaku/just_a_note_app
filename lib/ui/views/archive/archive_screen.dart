import 'package:flutter/material.dart' hide Theme;
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:just_a_note_app/core/date_time_ext.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/confirm_delete_note_dialog.dart';
import 'package:just_a_note_app/ui/views/note/note_card.dart';
import 'package:just_a_note_app/ui/views/note/note_editor_screen.dart';

import '../../../core/theme.dart';

class ArchiveScreen extends StatelessWidget {
  final NoteViewModel viewModel;
  final TagViewModel tagViewModel;
  final SettingsViewModel settingsViewModel;

  const ArchiveScreen({
    super.key,
    required this.viewModel,
    required this.tagViewModel,
    required this.settingsViewModel,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, settingsViewModel]),
      builder: (context, child) {
        final archiveNotes = viewModel.archiveNotes;

        if (archiveNotes.isEmpty) {
          return const _EmptyArchiveView();
        }

        return ListView.separated(
          padding: Theme.defaultPadding,
          itemCount: archiveNotes.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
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
                            content: const Text("Đã bỏ lưu trữ ghi chú"),
                            duration: const Duration(seconds: 3),
                            action: SnackBarAction(
                              label: "Hoàn tác",
                              onPressed: () {
                                viewModel.archiveNote(note.id);
                              },
                            ),
                          ),
                        );
                    },
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    child: const Icon(Icons.unarchive_outlined, size: 32),
                  ),
                  CustomSlidableAction(
                    onPressed: (context) async {
                      final messenger = ScaffoldMessenger.of(context);
                      final shouldDelete =
                          settingsViewModel.settings.confirmBeforeDelete
                          ? await ConfirmDelete.show(context, title: note.title)
                          : true;
                      if (shouldDelete == true) {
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
                    backgroundColor: Theme.dangerColor,
                    foregroundColor: Colors.white,
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(Theme.cardRadius),
                    ),
                    child: const Icon(Icons.delete_outline_rounded, size: 32),
                  ),
                ],
              ),
              child: NoteCard(
                note: note,
                maxLines: settingsViewModel.settings.maxPreviewLines,
                timeText: (note.updatedAt ?? note.createdAt).toRelativeString(),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => NoteEditorScreen(
                        viewModel: viewModel,
                        tagViewModel: tagViewModel,
                        settingsViewModel: settingsViewModel,
                        note: note,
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
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.archive_outlined, size: 64, color: Theme.hintColor),
          SizedBox(height: 12),
          Text(
            'Chưa có ghi chú lưu trữ',
            style: TextStyle(
              fontSize: Theme.fontSize,
              color: Theme.secondaryTextColor,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Vuốt ghi chú sang trái để chuyển vào lưu trữ',
            style: TextStyle(
              fontSize: Theme.fontSizeSmall,
              color: Theme.hintColor,
            ),
          ),
        ],
      ),
    );
  }
}
