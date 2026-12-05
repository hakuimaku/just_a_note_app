import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/app_screen.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/add_tag_dialog.dart';

class AppDrawer extends StatelessWidget {
  final AppScreen currentScreen;
  final ValueChanged<AppScreen> onNavigate;
  final TagViewModel tagViewModel;
  final Tag? selectedTag;
  final ValueChanged<Tag> onSelectTag;

  const AppDrawer({
    super.key,
    required this.currentScreen,
    required this.onNavigate,
    required this.tagViewModel,
    required this.selectedTag,
    required this.onSelectTag,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final dividerColor = colorScheme.onSurface.withValues(alpha: 0.10);

    // Dùng `Align` + `Material` + `ListView(shrinkWrap: true)` thay cho widget
    // `Drawer` mặc định vì `Drawer` ép giãn full chiều cao màn hình; cách này
    // giúp menu nổi dạng floating, ôm vừa nội dung và bo tròn cả 4 góc.
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Align(
          alignment: Alignment.topLeft,
          child: Material(
            color: semantic.chromeSurface,
            elevation: 4,
            shadowColor: colorScheme.onSurface.withValues(alpha: 0.18),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: SizedBox(
              width: 288,
              child: ListTileTheme(
                iconColor: semantic.textSecondary,
                textColor: colorScheme.onSurface,
                selectedColor: colorScheme.onPrimary,
                selectedTileColor: colorScheme.primary,
                shape: const StadiumBorder(),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.lg,
                      ),
                      child: Text(
                        'Just a Note App',
                        style: context.textTheme.titleMedium,
                      ),
                    ),

                    ListTile(
                      leading: const Icon(Icons.sticky_note_2_rounded),
                      title: const Text('Ghi chú'),
                      selected:
                          currentScreen == AppScreen.note &&
                          selectedTag == null,
                      onTap: () {
                        onNavigate(AppScreen.note);
                        Navigator.pop(context);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.checklist_rounded),
                      title: const Text('Công việc'),
                      selected: currentScreen == AppScreen.todo,
                      onTap: () {
                        onNavigate(AppScreen.todo);
                        Navigator.pop(context);
                      },
                    ),

                    Divider(height: AppSpacing.xl, color: dividerColor),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                        vertical: AppSpacing.sm,
                      ),
                      child: Text('Nhãn', style: context.textTheme.labelSmall),
                    ),
                    _buildTagList(
                      tagViewModel: tagViewModel,
                      currentScreen: currentScreen,
                      selectedTag: selectedTag,
                      onSelectTag: onSelectTag,
                    ),

                    Divider(height: AppSpacing.xl, color: dividerColor),
                    ListTile(
                      leading: const Icon(Icons.archive),
                      title: const Text('Lưu trữ'),
                      selected: currentScreen == AppScreen.archive,
                      onTap: () {
                        onNavigate(AppScreen.archive);
                        Navigator.pop(context);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.delete),
                      title: const Text('Thùng rác'),
                      selected: currentScreen == AppScreen.trash,
                      onTap: () {
                        onNavigate(AppScreen.trash);
                        Navigator.pop(context);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.settings),
                      title: const Text('Cài đặt'),
                      selected: currentScreen == AppScreen.settings,
                      onTap: () {
                        onNavigate(AppScreen.settings);
                        Navigator.pop(context);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.info),
                      title: const Text('Giới thiệu'),
                      selected: currentScreen == AppScreen.about,
                      onTap: () {
                        onNavigate(AppScreen.about);
                        Navigator.pop(context);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _buildTagList({
  required TagViewModel tagViewModel,
  required AppScreen currentScreen,
  required Tag? selectedTag,
  required ValueChanged<Tag> onSelectTag,
}) {
  return ListenableBuilder(
    listenable: tagViewModel,
    builder: (context, _) {
      final colorScheme = context.colorScheme;
      final semantic = context.semanticColors;
      final tags = tagViewModel.tags;

      if (tags.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          child: Text(
            'Chưa có nhãn nào',
            style: context.textTheme.bodyMedium?.copyWith(
              color: semantic.textMuted,
            ),
          ),
        );
      }

      return ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 144), // 3 item * 48px
        child: Material(
          type: MaterialType.transparency,
          clipBehavior: Clip.antiAlias,
          child: ListView.builder(
            shrinkWrap: true,
            itemExtent: 48,
            padding: EdgeInsets.zero,
            itemCount: tags.length,
            itemBuilder: (context, index) {
              final tag = tags[index];
              final isSelected =
                  currentScreen == AppScreen.note && selectedTag?.id == tag.id;

              return ListTile(
                dense: true,
                selected: isSelected,
                leading: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: tag.color,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(
                            color: colorScheme.onPrimary.withValues(
                              alpha: 0.45,
                            ),
                            width: 1,
                          )
                        : null,
                  ),
                ),
                title: Text(
                  tag.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.bodyLarge?.copyWith(
                    color: isSelected
                        ? colorScheme.onPrimary
                        : colorScheme.onSurface,
                    fontWeight: isSelected ? FontWeight.w600 : null,
                  ),
                ),
                trailing: IconButton(
                  icon: Icon(
                    Icons.edit,
                    size: AppIconSize.md,
                    color: isSelected
                        ? colorScheme.onPrimary
                        : semantic.textSecondary,
                  ),
                  onPressed: () => AddTagDialog.showEditDialog(
                    context,
                    tagViewModel: tagViewModel,
                    tag: tag,
                  ),
                ),
                onTap: () {
                  onSelectTag(tag);
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
      );
    },
  );
}
