import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/app_screen.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/add_tag_dialog.dart';

// Drawer sẽ gồm:
// Title app
// - Note: Main screen, hiển thị tất cả note, là app.dart
// - Todo: Screen hiển thị tất cả todo, chưa làm
// Tags: Dựa theo tag của note
// - Tag 1
// - Tag 2
// Archive
// Trash
// Settings
// About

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
    // Không cần bọc ListTileTheme thủ công nữa vì `AppTheme.light()` đã cấu hình
    // sẵn `listTileTheme` (selectedColor, selectedTileColor, shape) dùng chung.
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xl,
              ),
              child: Text(
                'Just a Note App',
                style: context.textTheme.titleMedium,
              ),
            ),

            // Main sections
            ListTile(
              leading: const Icon(Icons.note),
              title: const Text('Note'),
              selected: currentScreen == AppScreen.note && selectedTag == null,
              onTap: () {
                onNavigate(AppScreen.note);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.check_box),
              title: const Text('Todo'),
              selected: currentScreen == AppScreen.todo,
              onTap: () {
                onNavigate(AppScreen.todo);
                Navigator.pop(context);
              },
            ),

            // Tag section
            const Divider(height: AppSpacing.xl),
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

            // Other sections
            const Divider(height: AppSpacing.xl),
            ListTile(
              leading: const Icon(Icons.archive),
              title: const Text('Archive'),
              selected: currentScreen == AppScreen.archive,
              onTap: () {
                onNavigate(AppScreen.archive);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Trash'),
              selected: currentScreen == AppScreen.trash,
              onTap: () {
                onNavigate(AppScreen.trash);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Settings'),
              selected: currentScreen == AppScreen.settings,
              onTap: () {
                onNavigate(AppScreen.settings);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.info),
              title: const Text('About'),
              selected: currentScreen == AppScreen.about,
              onTap: () {
                onNavigate(AppScreen.about);
                Navigator.pop(context);
              },
            ),
          ],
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
              color: context.semanticColors.textMuted,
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
                // Nền mục đang chọn là sắc độ nhạt của accent nên giữ nguyên
                // màu tag ở icon vẫn dễ đọc và dễ nhận diện nhãn.
                leading: Icon(Icons.label, color: tag.color),
                title: Text(
                  tag.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.bodyLarge?.copyWith(
                    color: isSelected
                        ? context.colorScheme.primary
                        : context.colorScheme.onSurface,
                    fontWeight: isSelected ? FontWeight.w600 : null,
                  ),
                ),
                trailing: IconButton(
                  icon: Icon(
                    Icons.edit,
                    size: AppIconSize.md,
                    color: isSelected
                        ? context.colorScheme.primary
                        : context.semanticColors.textSecondary,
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
