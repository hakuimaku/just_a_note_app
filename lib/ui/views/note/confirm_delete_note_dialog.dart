import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';

class ConfirmDelete {
  static Future<bool?> show(
    BuildContext context, {
    String title = '',
    String? message,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        final semantic = dialogContext.semanticColors;

        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: semantic.danger),
              const SizedBox(width: AppSpacing.md),
              Text(
                'Xác nhận xóa',
                style: dialogContext.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          content: Text(
            message ??
                (title.trim().isNotEmpty
                    ? 'Bạn có chắc chắn muốn xóa ghi chú "$title" không?'
                    : 'Bạn có chắc chắn muốn xóa ghi chú này không?'),
            style: dialogContext.textTheme.bodyMedium?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              style: TextButton.styleFrom(
                foregroundColor: semantic.textSecondary,
              ),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: semantic.danger,
                foregroundColor: semantic.onAction,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );
  }
}
