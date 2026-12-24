import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/services/note_export_service.dart';

class NoteExportAction {
  bool _isExporting = false;

  Future<ExportConflictStrategy?> _showExportConflictDialog(
    BuildContext context,
    ThemeData theme, {
    required String fileName,
    required String destinationLabel,
  }) {
    return showDialog<ExportConflictStrategy>(
      context: context,
      builder: (dialogContext) => Theme(
        data: theme,
        child: AlertDialog(
          title: Text(
            'File đã tồn tại',
            style: dialogContext.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Text(
            'File "$fileName" đã có trong $destinationLabel. Bạn muốn ghi đè hay tự tạo tên mới?',
            style: dialogContext.textTheme.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, ExportConflictStrategy.rename),
              child: const Text('Tạo tên mới'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                ExportConflictStrategy.overwrite,
              ),
              style: TextButton.styleFrom(
                foregroundColor: dialogContext.colorScheme.error,
              ),
              child: const Text('Ghi đè'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> export(
    BuildContext context, {
    required String title,
    required String content,
    required AppSettings settings,
    required ThemeData theme,
    NoteExportService? exportService,
  }) async {
    if (_isExporting) return;
    final messenger = ScaffoldMessenger.of(context);

    if (title.trim().isEmpty && content.trim().isEmpty) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Nhập tiêu đề hoặc nội dung ghi chú trước khi xuất.'),
            duration: Duration(seconds: 2),
          ),
        );
      return;
    }

    _isExporting = true;
    try {
      final service = exportService ?? NoteExportService();

      var result = await service.exportNote(
        title: title,
        content: content,
        directoryUri: settings.exportPath,
        directoryLabel: settings.exportPathLabel,
        conflictStrategy: ExportConflictStrategy.ask,
      );

      if (result.status == NoteExportStatus.exists) {
        if (!context.mounted) return;
        final choice = await _showExportConflictDialog(
          context,
          theme,
          fileName: result.fileName,
          destinationLabel: result.destinationLabel,
        );
        if (!context.mounted || choice == null) return;

        result = await service.exportNote(
          title: title,
          content: content,
          directoryUri: settings.exportPath,
          directoryLabel: settings.exportPathLabel,
          conflictStrategy: choice,
          overrideFileName: result.fileName,
        );
      }

      if (!messenger.mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Đã xuất "${result.fileName}" vào ${result.destinationLabel}',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
    } on NoteExportException catch (e) {
      if (!messenger.mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(e.message),
            duration: const Duration(seconds: 3),
          ),
        );
    } finally {
      _isExporting = false;
    }
  }
}
