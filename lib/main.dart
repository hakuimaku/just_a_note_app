import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/ui/app.dart';

Future<void> main() async {
  // Bắt buộc có dòng này khi hàm main là async trước khi gọi runApp
  WidgetsFlutterBinding.ensureInitialized();
  // Nạp dữ liệu định dạng ngày tháng tiếng Việt và đặt làm mặc định cho toàn app
  await initializeDateFormatting('vi_VN', null);
  Intl.defaultLocale = 'vi_VN';
  runApp(
    MaterialApp(
      title: 'Just a Note App',
      // Gắn ThemeData tập trung ở cấp MaterialApp để mọi widget con tự kế thừa
      // qua Theme.of(context) thay vì gán màu/viền thủ công từng màn hình.
      theme: AppTheme.light(),
      home: const App(),
      debugShowCheckedModeBanner: false,
    ),
  );
}
