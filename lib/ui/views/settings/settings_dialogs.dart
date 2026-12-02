import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';

import '../../../core/theme.dart';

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
        backgroundColor: Theme.backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Theme.cardRadius),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: Theme.fontSize,
            fontWeight: FontWeight.bold,
            color: Theme.foregroundColor,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options.map((opt) {
            final isSelected = opt.value == currentValue;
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
              onTap: () => Navigator.pop(dialogContext, opt.value),
            );
          }).toList(),
        ),
      ),
    );
  }

  // Hộp thoại chọn Thứ tự sắp xếp ghi chú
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

  // Hộp thoại chọn Số dòng xem trước nội dung trên thẻ NoteCard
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
