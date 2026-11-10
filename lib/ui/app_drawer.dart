import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/core/theme.dart';
import 'package:just_a_note_app/models/app_screen.dart';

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

  const AppDrawer({
    super.key,
    required this.currentScreen,
    required this.onNavigate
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
            selected: currentScreen == AppScreen.note,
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
          // Cần build list
          const Divider(),
          const ListTile(
            leading: Icon(Icons.label),
            title: Text('Nhãn'),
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

    return Drawer(
      child: SafeArea(
        child: listTileTheme,
      ),
    );
  }
}
