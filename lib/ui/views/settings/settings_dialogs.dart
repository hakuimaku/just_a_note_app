import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';

import '../../../core/theme.dart';

class SettingsDialogs {
  // Hộp thoại chọn Thứ tự sắp xếp ghi chú
  static Future<void> showSortOrderDialog(
    BuildContext context,
    SettingsViewModel settingsViewModel,
  ) async {
    final currentOrder = settingsViewModel.settings.sortOrder;
    final selected = await showDialog<NoteSortOrder>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Theme.cardRadius),
        ),
        title: const Text(
          'Sắp xếp ghi chú theo',
          style: TextStyle(
            fontSize: Theme.fontSize,
            fontWeight: FontWeight.bold,
            color: Theme.foregroundColor,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: NoteSortOrder.values.map((order) {
            final isSelected = order == currentOrder;
            return ListTile(
              leading: Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: isSelected ? Theme.primaryColor : Theme.hintColor,
              ),
              title: Text(
                order.label,
                style: const TextStyle(fontSize: Theme.fontSizeSmall),
              ),
              onTap: () => Navigator.pop(dialogContext, order),
            );
          }).toList(),
        ),
      ),
    );
    if (selected != null) {
      await settingsViewModel.setSortOrder(selected);
    }
  }

  // Hộp thoại chọn Số dòng xem trước nội dung trên thẻ NoteCard
  static Future<void> showPreviewLinesDialog(
    BuildContext context,
    SettingsViewModel settingsViewModel,
  ) async {
    final currentLines = settingsViewModel.settings.maxPreviewLines;
    const options = [
      (lines: 2, label: '2 dòng (Gọn gàng)'),
      (lines: 3, label: '3 dòng (Mặc định)'),
      (lines: 5, label: '5 dòng (Chi tiết)'),
    ];

    final selected = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Theme.cardRadius),
        ),
        title: const Text(
          'Số dòng xem trước trên thẻ',
          style: TextStyle(
            fontSize: Theme.fontSize,
            fontWeight: FontWeight.bold,
            color: Theme.foregroundColor,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options.map((opt) {
            final isSelected = opt.lines == currentLines;
            return ListTile(
              leading: Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: isSelected ? Theme.primaryColor : Theme.hintColor,
              ),
              title: Text(
                opt.label,
                style: const TextStyle(fontSize: Theme.fontSizeSmall),
              ),
              onTap: () => Navigator.pop(dialogContext, opt.lines),
            );
          }).toList(),
        ),
      ),
    );
    if (selected != null) {
      await settingsViewModel.setMaxPreviewLines(selected);
    }
  }
}
