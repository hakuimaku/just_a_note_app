import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';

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
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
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
}
