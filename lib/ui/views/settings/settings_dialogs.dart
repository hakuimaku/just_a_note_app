import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';

enum ExportPathAction { pickNew, resetDefault }

class SettingsDialogs {
  static Future<bool> showSignOutConfirmDialog(
    BuildContext context, {
    String? email,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Đăng xuất tài khoản?',
          style: dialogContext.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          email != null && email.isNotEmpty
              ? 'Bạn có chắc muốn đăng xuất khỏi $email?'
              : 'Bạn có chắc muốn đăng xuất khỏi tài khoản Google?',
          style: dialogContext.textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: dialogContext.colorScheme.error,
            ),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  static Future<ExportPathAction?> showExportPathActionDialog(
    BuildContext context, {
    required String currentLabel,
  }) {
    return showDialog<ExportPathAction>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Thư mục xuất ghi chú (.txt)',
          style: dialogContext.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xxl,
                vertical: AppSpacing.xs,
              ),
              child: Text(
                'Hiện tại: $currentLabel',
                style: dialogContext.textTheme.bodySmall,
              ),
            ),
            ListTile(
              leading: Icon(
                Icons.folder_rounded,
                color: dialogContext.colorScheme.primary,
              ),
              title: Text(
                'Chọn thư mục khác',
                style: dialogContext.textTheme.bodyMedium,
              ),
              onTap: () => Navigator.pop(dialogContext, ExportPathAction.pickNew),
            ),
            ListTile(
              leading: Icon(
                Icons.restore_rounded,
                color: dialogContext.semanticColors.textMuted,
              ),
              title: Text(
                'Khôi phục mặc định (Downloads)',
                style: dialogContext.textTheme.bodyMedium,
              ),
              onTap: () =>
                  Navigator.pop(dialogContext, ExportPathAction.resetDefault),
            ),
          ],
        ),
      ),
    );
  }
}
