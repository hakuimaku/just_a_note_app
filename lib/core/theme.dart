import 'package:flutter/material.dart';

class Theme {
  static const String fontFamily = 'Roboto';
  static const double fontSize = 16.0;
  static const double fontSizeAppTitle = 24.0;
  static const double fontSizeNoteTitle = 18.0;
  static const double fontSizeSmall = 14.0;
  static const double fontSizeCaption = 12.0;

  static const Color backgroundColor = Color(0xFFFFFFFF);

  static const Color primaryColor = Color.fromARGB(255, 34, 126, 168);
  static const Color foregroundColor = Color(0xFF000000);
  static const Color dangerColor = Color(0xFFE53935);
  static const Color hintColor = Color(0xFF9E9E9E,); // Màu chữ dành cho text gợi ý cho phần editor
  static const Color secondaryTextColor = Color(0xFF616161); // Chữ phụ
  static const Color borderColor = Color(0xFFE0E0E0); // Viền thẻ
  static const double cardRadius = 12.0; // Bo góc thẻ

  static const EdgeInsets defaultPadding = EdgeInsets.all(16.0);
  static const EdgeInsets editorPadding = EdgeInsets.symmetric(
    horizontal: 16.0,
  ); // Padding cho phần editor
  // List Lề dưới 88 để nút + không che note cuối
  static const EdgeInsets listPadding = EdgeInsets.fromLTRB(
    16.0,
    16.0,
    16.0,
    88.0,
  );
}
