import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:just_a_note_app/ui/app.dart';

Future<void> main() async {
  // Bắt buộc có dòng này khi hàm main là async trước khi gọi runApp
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  // Nạp dữ liệu định dạng ngày tháng tiếng Việt và đặt làm mặc định cho toàn app
  await initializeDateFormatting('vi_VN', null);
  Intl.defaultLocale = 'vi_VN';
  runApp(const App());
}
