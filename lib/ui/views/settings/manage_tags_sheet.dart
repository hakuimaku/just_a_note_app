import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/add_tag_dialog.dart';
import 'package:just_a_note_app/ui/views/note/confirm_delete_note_dialog.dart';

import '../../../core/theme.dart';

class ManageTagsSheet extends StatelessWidget {
  final TagViewModel tagViewModel;

  const ManageTagsSheet({super.key, required this.tagViewModel});

  static Future<void> show(BuildContext context, TagViewModel tagViewModel) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Theme.backgroundColor,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(Theme.cardRadius),
        ),
      ),
      builder: (_) => ManageTagsSheet(tagViewModel: tagViewModel),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: tagViewModel,
        builder: (context, _) {
          final tags = tagViewModel.tags;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Quản lý nhãn dán',
                      style: TextStyle(
                        fontSize: Theme.fontSizeNoteTitle,
                        fontWeight: FontWeight.bold,
                        color: Theme.foregroundColor,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final result = await AddTagDialog.show(
                          context,
                          existingNames: tags.map((t) => t.name).toList(),
                        );
                        if (result == null) return;
                        await tagViewModel.addTag(
                          result.name,
                          color: result.color,
                        );
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Thêm mới'),
                    ),
                  ],
                ),
                const Divider(color: Theme.borderColor),
                if (tags.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'Chưa có nhãn nào',
                      style: TextStyle(color: Theme.hintColor),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: tags.length,
                      itemBuilder: (context, index) {
                        final tag = tags[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.label, color: tag.color),
                          title: Text(tag.name),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Nút Sửa nhãn
                              IconButton(
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 20,
                                  color: Theme.secondaryTextColor,
                                ),
                                onPressed: () async {
                                  final otherNames = tags
                                      .where((t) => t.id != tag.id)
                                      .map((t) => t.name)
                                      .toList();
                                  final result = await AddTagDialog.show(
                                    context,
                                    existingNames: otherNames,
                                    initialTag: tag,
                                  );
                                  if (result == null || tag.id == null) return;
                                  await tagViewModel.updateTag(
                                    tag.id!,
                                    result.name,
                                    color: result.color,
                                  );
                                },
                              ),
                              // Nút Xóa nhãn (Gỡ nhãn khỏi các ghi chú nhưng không xóa ghi chú)
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: Theme.dangerColor,
                                ),
                                onPressed: () async {
                                  if (tag.id == null) return;
                                  final shouldDelete = await ConfirmDelete.show(
                                    context,
                                    message:
                                        'Xóa nhãn "${tag.name}"? Nhãn này sẽ bị gỡ khỏi tất cả ghi chú, nhưng ghi chú của bạn sẽ không bị xóa.',
                                  );
                                  if (shouldDelete == true) {
                                    await tagViewModel.deleteTag(tag.id!);
                                  }
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
