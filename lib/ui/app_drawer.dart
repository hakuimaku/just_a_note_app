import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/core/theme.dart';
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
    final listTileTheme = ListTileTheme(
      selectedColor: Theme.backgroundColor,
      selectedTileColor: Theme.primaryColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Theme.cardRadius),
      ),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 12.0),
        children: [
          // Drawer header
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.0, vertical: 16.0),
            child: Text(
              'Just a Note App',
              style: TextStyle(
                fontSize: Theme.fontSizeNoteTitle,
                fontWeight: FontWeight.bold,
              ),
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
          const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Text(
              "Nhãn",
              style: TextStyle(
                fontSize: Theme.fontSizeSmall,
                color: Theme.secondaryTextColor,
              ),
            ),
          ),
          _buildTagList(
            tagViewModel: tagViewModel,
            currentScreen: currentScreen,
            selectedTag: selectedTag,
            onSelectTag: onSelectTag,
          ),

          // Other sections
          const Divider(),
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
    );

    return Drawer(child: SafeArea(child: listTileTheme));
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
        return const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Text(
            'Chưa có nhãn nào',
            style: TextStyle(
              fontSize: Theme.fontSizeSmall,
              color: Theme.hintColor,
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
                leading: Icon(
                  Icons.label,
                  color: isSelected ? Theme.backgroundColor : tag.color,
                ),
                title: Text(
                  tag.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: Theme.fontSize,
                    color: isSelected
                        ? Theme.backgroundColor
                        : Theme.foregroundColor,
                  ),
                ),
                trailing: IconButton(
                  icon: Icon(
                    Icons.edit,
                    color: isSelected
                        ? Theme.backgroundColor
                        : Theme.secondaryTextColor,
                  ),
                  onPressed: () async {
                    // Loại trừ chính tên tag đang sửa khi check trùng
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
