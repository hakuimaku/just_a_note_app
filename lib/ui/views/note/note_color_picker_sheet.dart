import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';

class NoteColorPickerSheet extends StatelessWidget {
  final int? selectedColor;

  const NoteColorPickerSheet({super.key, required this.selectedColor});

  /// Trả về:
  /// - `(-1)` nếu chọn Mặc định (xóa màu)
  /// - mã màu ARGB nếu chọn màu mới
  /// - `null` nếu đóng mà không chọn
  static Future<int?> show(
    BuildContext context, {
    int? selectedColor,
    Color? backgroundColor,
  }) {
    return showModalBottomSheet<int>(
      context: context,
      backgroundColor: backgroundColor,
      builder: (_) => NoteColorPickerSheet(selectedColor: selectedColor),
    );
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return SafeArea(
      child: Padding(
        padding: AppInsets.sheet,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Màu nền ghi chú', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.lg,
              children: [
                // Ô chọn màu Mặc định (không màu)
                _ColorCircle(
                  color: colorScheme.surface,
                  label: 'Mặc định',
                  isSelected: selectedColor == null,
                  borderColor: semantic.border,
                  onTap: () => Navigator.pop(context, -1),
                  child: selectedColor == null
                      ? Icon(
                          Icons.check,
                          size: AppIconSize.sm,
                          color: colorScheme.onSurface,
                        )
                      : Icon(
                          Icons.format_color_reset_outlined,
                          size: AppIconSize.sm,
                          color: semantic.textMuted,
                        ),
                ),
                // 8 màu nền sáng dịu mắt
                for (final item in AppColors.noteBackgroundColors)
                  _ColorCircle(
                    color: item.color,
                    label: item.label,
                    isSelected: selectedColor == item.color.toARGB32(),
                    borderColor: selectedColor == item.color.toARGB32()
                        ? colorScheme.onSurface
                        : Colors.black.withValues(alpha: 0.12),
                    onTap: () => Navigator.pop(context, item.color.toARGB32()),
                    child: selectedColor == item.color.toARGB32()
                        ? Icon(
                            Icons.check,
                            size: AppIconSize.sm,
                            color: AppColors.onColor(item.color),
                          )
                        : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorCircle extends StatelessWidget {
  final Color color;
  final String label;
  final bool isSelected;
  final Color borderColor;
  final VoidCallback onTap;
  final Widget? child;

  const _ColorCircle({
    required this.color,
    required this.label,
    required this.isSelected,
    required this.borderColor,
    required this.onTap,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: borderColor,
              width: isSelected ? 2.5 : 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
