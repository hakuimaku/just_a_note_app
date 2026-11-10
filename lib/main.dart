import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/ui/app.dart';

import 'core/theme.dart';

import 'package:intl/date_symbol_data_local.dart'; // MỚI: nạp dữ liệu ngôn ngữ
import 'package:intl/intl.dart'; // MỚI: đặt locale mặc định

Future<void> main() async {
  // Bắt buộc có dòng này khi hàm main là async trước khi gọi runApp
  WidgetsFlutterBinding.ensureInitialized();
  // Nạp dữ liệu định dạng ngày tháng tiếng Việt và đặt làm mặc định cho toàn app
  await initializeDateFormatting('vi_VN', null);
  Intl.defaultLocale = 'vi_VN';
  runApp(
    MaterialApp(
      title: 'Just a Note App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Theme.primaryColor,
          primary: Theme.primaryColor,
        ),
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
      home: App(),
      debugShowCheckedModeBanner: false,
    ),
  );
}
