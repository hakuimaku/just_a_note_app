import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';

class ConfirmDeleteResult {
  final bool confirmed;
  final bool deleteLinkedTodos;

  const ConfirmDeleteResult({
    required this.confirmed,
    this.deleteLinkedTodos = false,
  });
}

class ConfirmDelete {
  static Future<bool?> show(
    BuildContext context, {
    String title = '',
    String? message,
  }) async {
    final result = await showWithTodoOption(
      context,
      title: title,
      message: message,
    );
    return result?.confirmed;
  }

  static Future<ConfirmDeleteResult?> showWithTodoOption(
    BuildContext context, {
    String title = '',
    String? message,
    int linkedTodoCount = 0,
  }) {
    var deleteLinkedTodos = false;
    return showDialog<ConfirmDeleteResult>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        final semantic = dialogContext.semanticColors;

        return StatefulBuilder(
          builder: (context, setDialogState) {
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
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message ??
                        (title.trim().isNotEmpty
                            ? 'Bạn có chắc chắn muốn xóa ghi chú "$title" không?'
                            : 'Bạn có chắc chắn muốn xóa ghi chú này không?'),
                    style: dialogContext.textTheme.bodyMedium?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                  if (linkedTodoCount > 0) ...[
                    const SizedBox(height: AppSpacing.md),
                    CheckboxListTile(
                      value: deleteLinkedTodos,
                      onChanged: (value) {
                        setDialogState(() {
                          deleteLinkedTodos = value ?? false;
                        });
                      },
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      activeColor: semantic.danger,
                      title: Text(
                        'Xóa luôn $linkedTodoCount công việc đi kèm',
                        style: dialogContext.textTheme.bodySmall?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    const ConfirmDeleteResult(confirmed: false),
                  ),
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
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    ConfirmDeleteResult(
                      confirmed: true,
                      deleteLinkedTodos: deleteLinkedTodos,
                    ),
                  ),
                  child: const Text('Xóa'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
