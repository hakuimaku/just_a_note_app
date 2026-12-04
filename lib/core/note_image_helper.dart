import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class NoteImageHelper {
  NoteImageHelper._();

  // Copy ảnh từ thư mục tạm vào thư mục riêng của ứng dụng
  static Future<String> saveImageLocally(XFile pickedFile) async {
    final appDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(appDir.path, 'note_images'));
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    final ext = p.extension(pickedFile.path);
    final fileName =
        'note_${DateTime.now().millisecondsSinceEpoch}${ext.isEmpty ? '.jpg' : ext}';
    final destPath = p.join(imagesDir.path, fileName);

    final savedFile = await File(pickedFile.path).copy(destPath);
    return savedFile.path;
  }

  // Xóa file ảnh cục bộ (nếu tồn tại) để giải phóng dung lượng
  static Future<void> deleteLocalImage(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Bỏ qua nếu file đã bị xóa trước đó
    }
  }
}