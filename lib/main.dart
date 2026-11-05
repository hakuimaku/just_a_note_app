import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/ui/app.dart';
import 'core/theme.dart';

void main() {
  runApp(
    MaterialApp(
      title: 'Just a Note App',
      theme: ThemeData(
        primaryColor: Theme.primaryColor,
        scaffoldBackgroundColor: Theme.backgroundColor,
        textTheme: TextTheme(
          bodyMedium: TextStyle(
            fontFamily: Theme.fontFamily,
            fontSize: Theme.fontSize,
            color: Theme.foregroundColor,
          ),
        ),
      ),
      home: NoteApp(),
      debugShowCheckedModeBanner: false,
    )
  );
}