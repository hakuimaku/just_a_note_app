import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';

enum ExportPathAction { pickNew, resetDefault }

class SettingsDialogs {
  // Hàm dùng chung hiển thị hộp thoại chọn 1 giá trị
  static Future<T?> showSelectionDialog<T>(
    BuildContext context, {
    required String title,
    required T currentValue,
    required List<({T value, String label})> options,
  }) {
    return showDialog<T>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          title,
          style: dialogContext.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options.map((opt) {
            final isSelected = opt.value == currentValue;
            return ListTile(
              leading: Icon(
                isSelected ? Icons.check_circle_rounded : Icons.circle,
                color: isSelected
                    ? dialogContext.colorScheme.primary
                    : dialogContext.semanticColors.textMuted,
              ),
              title: Text(opt.label, style: dialogContext.textTheme.bodyMedium),
              onTap: () => Navigator.pop(dialogContext, opt.value),
            );
          }).toList(),
        ),
      ),
    );
  }

  static Future<void> showSortOrderDialog(
    BuildContext context,
    SettingsViewModel settingsViewModel,
  ) async {
    final selected = await showSelectionDialog<NoteSortOrder>(
      context,
      title: 'Sắp xếp ghi chú theo',
      currentValue: settingsViewModel.settings.sortOrder,
      options: NoteSortOrder.values
          .map((order) => (value: order, label: order.label))
          .toList(),
    );
    if (selected != null) {
      await settingsViewModel.setSortOrder(selected);
    }
  }

  static Future<void> showPreviewLinesDialog(
    BuildContext context,
    SettingsViewModel settingsViewModel,
  ) async {
    final selected = await showSelectionDialog<int>(
      context,
      title: 'Số dòng xem trước trên thẻ',
      currentValue: settingsViewModel.settings.maxPreviewLines,
      options: const [
        (value: 2, label: '2 dòng (Gọn gàng)'),
        (value: 3, label: '3 dòng (Mặc định)'),
        (value: 5, label: '5 dòng (Chi tiết)'),
      ],
    );
    if (selected != null) {
      await settingsViewModel.setMaxPreviewLines(selected);
    }
  }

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
