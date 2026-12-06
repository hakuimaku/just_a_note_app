import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

enum ExportConflictStrategy { ask, overwrite, rename }

enum NoteExportStatus { written, exists }

class PickedExportDirectory {
  final String uri;
  final String label;

  const PickedExportDirectory({required this.uri, required this.label});
}

class NoteExportResult {
  final NoteExportStatus status;
  final String fileName;
  final String destinationLabel;

  const NoteExportResult({
    required this.status,
    required this.fileName,
    required this.destinationLabel,
  });
}

class NoteExportException implements Exception {
  final String message;
  final bool isPermissionRevoked;

  const NoteExportException(this.message, {this.isPermissionRevoked = false});

  @override
  String toString() => message;
}

class NoteExportService {
  static const String defaultDirectoryLabel = 'Downloads';
  static const String channelName = 'com.example.just_a_note_app/note_export';
  static const MethodChannel _defaultChannel = MethodChannel(channelName);

  final MethodChannel _channel;
  final bool _useNativeChannel;

  NoteExportService({MethodChannel? channel, bool? useNativeChannel})
    : _channel = channel ?? _defaultChannel,
      _useNativeChannel =
          useNativeChannel ?? (!kIsWeb && Platform.isAndroid);

  static String formatNoteText({
    required String title,
    required String content,
  }) {
    final trimmedTitle = title.trim();
    final trimmedContent = content.trim();
    if (trimmedTitle.isEmpty && trimmedContent.isEmpty) {
      return '';
    }
    if (trimmedTitle.isEmpty) return trimmedContent;
    if (trimmedContent.isEmpty) return trimmedTitle;
    return '$trimmedTitle\n\n$trimmedContent';
  }

  static String buildFileName(String title, {DateTime? now}) {
    final sanitized = title
        .replaceAll(RegExp(r'[\\/:*?"<>|\r\n\t]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceAll(RegExp(r'^\.+|\.+$'), '')
        .trim();

    if (sanitized.isEmpty) {
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(now ?? DateTime.now());
      return 'ghi_chu_$stamp.txt';
    }

    final withoutExt = sanitized.toLowerCase().endsWith('.txt')
        ? sanitized.substring(0, sanitized.length - 4).trim()
        : sanitized;

    if (withoutExt.isEmpty) {
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(now ?? DateTime.now());
      return 'ghi_chu_$stamp.txt';
    }

    // Cắt an toàn theo rune để tránh tách đôi ký tự Unicode/emoji
    final runes = withoutExt.runes;
    final shortened = runes.length > 60
        ? String.fromCharCodes(runes.take(60)).trim()
        : withoutExt;

    return '$shortened.txt';
  }

  Future<PickedExportDirectory?> pickExportDirectory() async {
    if (!_useNativeChannel) {
      throw const NoteExportException(
        'Chọn thư mục tùy chỉnh hiện chỉ hỗ trợ trên Android.',
      );
    }

    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'pickExportDirectory',
      );
      if (raw == null) return null;
      final uri = (raw['uri'] as String?)?.trim();
      if (uri == null || uri.isEmpty) return null;
      final label = (raw['label'] as String?)?.trim();
      return PickedExportDirectory(
        uri: uri,
        label: label != null && label.isNotEmpty ? label : uri,
      );
    } on PlatformException catch (e) {
      throw NoteExportException(
        e.message ?? 'Không thể chọn thư mục lưu file.',
      );
    }
  }

  Future<NoteExportResult> exportNote({
    required String title,
    required String content,
    String? directoryUri,
    String? directoryLabel,
    ExportConflictStrategy conflictStrategy = ExportConflictStrategy.ask,
    DateTime? now,
    String? overrideFileName,
  }) async {
    final formattedText = formatNoteText(title: title, content: content);
    if (formattedText.isEmpty) {
      throw const NoteExportException(
        'Ghi chú đang trống, hãy nhập tiêu đề hoặc nội dung trước khi xuất.',
      );
    }

    final fileName = overrideFileName ?? buildFileName(title, now: now);
    final normalizedUri = directoryUri?.trim();
    final hasCustomDir = normalizedUri != null && normalizedUri.isNotEmpty;
    final effectiveLabel = hasCustomDir
        ? (directoryLabel != null && directoryLabel.trim().isNotEmpty
              ? directoryLabel.trim()
              : normalizedUri)
        : defaultDirectoryLabel;

    if (_useNativeChannel) {
      return _exportViaNativeChannel(
        fileName: fileName,
        formattedText: formattedText,
        directoryUri: hasCustomDir ? normalizedUri : null,
        destinationLabel: effectiveLabel,
        conflictStrategy: conflictStrategy,
      );
    }

    return _exportViaDartIo(
      fileName: fileName,
      formattedText: formattedText,
      directoryPath: hasCustomDir ? normalizedUri : null,
      destinationLabel: effectiveLabel,
      conflictStrategy: conflictStrategy,
    );
  }

  Future<NoteExportResult> _exportViaNativeChannel({
    required String fileName,
    required String formattedText,
    required String? directoryUri,
    required String destinationLabel,
    required ExportConflictStrategy conflictStrategy,
  }) async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'writeTxtFile',
        <String, dynamic>{
          'fileName': fileName,
          'content': formattedText,
          'treeUri': directoryUri,
          'conflictStrategy': conflictStrategy.name,
        },
      );
      if (raw == null) {
        throw const NoteExportException('Không nhận được phản hồi khi xuất file.');
      }

      final statusStr = raw['status'] as String?;
      final actualName = (raw['fileName'] as String?) ?? fileName;

      if (statusStr == 'exists') {
        return NoteExportResult(
          status: NoteExportStatus.exists,
          fileName: actualName,
          destinationLabel: destinationLabel,
        );
      }

      return NoteExportResult(
        status: NoteExportStatus.written,
        fileName: actualName,
        destinationLabel: destinationLabel,
      );
    } on PlatformException catch (e) {
      throw NoteExportException(
        e.message ?? 'Không thể xuất ghi chú ra file .txt.',
        isPermissionRevoked: e.code == 'PERMISSION_REVOKED',
      );
    }
  }

  Future<NoteExportResult> _exportViaDartIo({
    required String fileName,
    required String formattedText,
    required String? directoryPath,
    required String destinationLabel,
    required ExportConflictStrategy conflictStrategy,
  }) async {
    final Directory targetDir;
    if (directoryPath != null) {
      targetDir = Directory(directoryPath);
    } else {
      targetDir =
          await getDownloadsDirectory() ??
          await getApplicationDocumentsDirectory();
    }

    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final initialFile = File(p.join(targetDir.path, fileName));
    if (await initialFile.exists()) {
      switch (conflictStrategy) {
        case ExportConflictStrategy.ask:
          return NoteExportResult(
            status: NoteExportStatus.exists,
            fileName: fileName,
            destinationLabel: destinationLabel,
          );
        case ExportConflictStrategy.overwrite:
          await initialFile.writeAsString(formattedText);
          return NoteExportResult(
            status: NoteExportStatus.written,
            fileName: fileName,
            destinationLabel: destinationLabel,
          );
        case ExportConflictStrategy.rename:
          final uniqueName = await _findUniqueDartIoFileName(
            targetDir,
            fileName,
          );
          final renamedFile = File(p.join(targetDir.path, uniqueName));
          await renamedFile.writeAsString(formattedText);
          return NoteExportResult(
            status: NoteExportStatus.written,
            fileName: uniqueName,
            destinationLabel: destinationLabel,
          );
      }
    }

    await initialFile.writeAsString(formattedText);
    return NoteExportResult(
      status: NoteExportStatus.written,
      fileName: fileName,
      destinationLabel: destinationLabel,
    );
  }

  Future<String> _findUniqueDartIoFileName(
    Directory dir,
    String fileName,
  ) async {
    final dotIndex = fileName.lastIndexOf('.');
    final base = dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
    final ext = dotIndex > 0 ? fileName.substring(dotIndex) : '';

    var index = 1;
    while (true) {
      final candidate = '$base ($index)$ext';
      if (!await File(p.join(dir.path, candidate)).exists()) {
        return candidate;
      }
      index++;
    }
  }
}
