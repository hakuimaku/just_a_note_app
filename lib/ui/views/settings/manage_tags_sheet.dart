import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/add_tag_dialog.dart';
import 'package:just_a_note_app/ui/views/note/confirm_delete_note_dialog.dart';

class ManageTagsSheet extends StatelessWidget {
  final TagViewModel tagViewModel;

  const ManageTagsSheet({super.key, required this.tagViewModel});

  static Future<void> show(BuildContext context, TagViewModel tagViewModel) {
    return showModalBottomSheet(
      context: context,
      builder: (_) => ManageTagsSheet(tagViewModel: tagViewModel),
    );
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;

    return SafeArea(
      child: ListenableBuilder(
        listenable: tagViewModel,
        builder: (context, _) {
          final tags = tagViewModel.tags;
          return Padding(
            padding: AppInsets.sheet,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Quản lý nhãn dán',
                      style: context.textTheme.titleMedium,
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
                      icon: const Icon(Icons.add, size: AppIconSize.sm),
                      label: const Text('Thêm mới'),
                    ),
                  ],
                ),
                const Divider(),
                if (tags.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xxxl,
                    ),
                    child: Text(
                      'Chưa có nhãn nào',
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: semantic.textMuted,
                      ),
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
                              IconButton(
                                icon: Icon(
                                  Icons.edit_outlined,
                                  size: AppIconSize.md,
                                  color: semantic.textSecondary,
                                ),
                                onPressed: () => AddTagDialog.showEditDialog(
                                  context,
                                  tagViewModel: tagViewModel,
                                  tag: tag,
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: AppIconSize.md,
                                  color: semantic.danger,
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
