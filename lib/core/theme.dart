import 'package:flutter/material.dart';

class Theme {
  static const String fontFamily = 'Roboto';
  static const double fontSize = 16.0;
  static const double fontSizeAppTitle = 24.0;
  static const double fontSizeNoteTitle = 18.0; // MỚI (list): tiêu đề trong thẻ
  static const double fontSizeSmall = 14.0; // MỚI (list): nội dung xem trước
  static const double fontSizeCaption = 12.0; // MỚI (list): thời gian

  static const Color backgroundColor = Color(0xFFFFFFFF);

  static const Color primaryColor = Color.fromARGB(255, 34, 126, 168);
  static const Color foregroundColor = Color(0xFF000000);
  static const Color dangerColor = Color(0xFFE53935);
  static const Color hintColor = Color(
    0xFF9E9E9E,
  ); //MỚI:màu chữ dành cho text gợi ý cho phần editor
  static const Color secondaryTextColor = Color(
    0xFF616161,
  ); // MỚI (list): chữ phụ
  static const Color borderColor = Color(0xFFE0E0E0); // MỚI (list): viền thẻ
  static const double cardRadius = 12.0; // MỚI (list): bo góc thẻ

  static const EdgeInsets defaultPadding = EdgeInsets.all(16.0);
  static const EdgeInsets editorPadding = EdgeInsets.symmetric(
    horizontal: 16.0,
  ); //MỚI:padding cho phần editor
  // MỚI (list): lề dưới 88 để nút + không che note cuối
  static const EdgeInsets listPadding = EdgeInsets.fromLTRB(
    16.0,
    16.0,
    16.0,
    88.0,
  );
}
