/// Barrel file (file gom export): từ khóa `export` chuyển tiếp toàn bộ class
/// public của `app_theme.dart` và `app_tokens.dart` ra ngoài, nên các màn hình
/// chỉ cần 1 dòng `import 'package:just_a_note_app/core/theme/theme.dart';`.
///
/// Từ khóa `library;` khai báo comment `///` phía trên là tài liệu cấp file
/// (bắt buộc bởi rule `dangling_library_doc_comments` của Dart analyzer).
library;

export 'app_theme.dart';
export 'app_tokens.dart';
