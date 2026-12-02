import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';

class AddTagDialog {
  static Future<({String name, Color color})?> show(
    BuildContext context, {
    List<String> existingNames = const [],
    Tag? initialTag,
  }) {
    return showDialog<({String name, Color color})>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _AddTagDialogContent(
        existingNames: existingNames,
        initialTag: initialTag,
      ),
    );
  }

  // Hàm dùng chung để mở hộp thoại sửa nhãn (tránh lặp code giữa Drawer và Settings)
  static Future<void> showEditDialog(
    BuildContext context, {
    required TagViewModel tagViewModel,
    required Tag tag,
  }) async {
    if (tag.id == null) return;
    final otherNames = tagViewModel.tags
        .where((t) => t.id != tag.id)
        .map((t) => t.name)
        .toList();
    final result = await show(
      context,
      existingNames: otherNames,
      initialTag: tag,
    );
    if (result == null) return;
    await tagViewModel.updateTag(tag.id!, result.name, color: result.color);
  }
}

class _AddTagDialogContent extends StatefulWidget {
  const _AddTagDialogContent({
    required this.existingNames,
    required this.initialTag,
  });

  final List<String> existingNames;
  final Tag? initialTag;

  @override
  State<_AddTagDialogContent> createState() => _AddTagDialogContentState();
}

class _AddTagDialogContentState extends State<_AddTagDialogContent> {
  final TextEditingController _nameController = TextEditingController();
  Color _selectedColor = AppColors.defaultTagColor;
  String? _errorText;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialTag != null) {
      _nameController.text = widget.initialTag!.name;
      _selectedColor = widget.initialTag!.color;
    }
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorText = 'Vui lòng nhập tên nhãn';
      });
      return;
    }
    final isDuplicate = widget.existingNames.any(
      (existing) => existing.trim().toLowerCase() == name.toLowerCase(),
    );
    if (isDuplicate) {
      setState(() => _errorText = 'Nhãn này đã tồn tại');
      return;
    }

    Navigator.pop(context, (name: name, color: _selectedColor));
  }

  @override
  Widget build(BuildContext context) {
    final initialColor = widget.initialTag?.color;
    // Giữ hiển thị màu cũ nếu nhãn được tạo trước khi đổi sang palette sẫm mới.
    final palette = <Color>[
      if (initialColor != null && !AppColors.tagColors.contains(initialColor))
        initialColor,
      ...AppColors.tagColors,
    ];

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.label, color: context.colorScheme.primary),
          const SizedBox(width: AppSpacing.md),
          Text(
            widget.initialTag == null ? 'Thêm nhãn mới' : 'Chỉnh sửa nhãn',
            style: context.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _nameController,
            autofocus: false,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_errorText != null) {
                setState(() => _errorText = null);
              }
            },
            decoration: InputDecoration(
              hintText: 'Tên nhãn',
              errorText: _errorText,
              isDense: true,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Column(
            children: [
              for (int row = 0; row < palette.length; row += 4) ...[
                if (row > 0) const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final color in palette.skip(row).take(4))
                      _buildColorSwatch(context, color),
                    // Bù ô trống để giữ đúng 4 cột nếu có thêm màu cũ ngoài bảng 8 màu.
                    for (
                      int pad = palette.skip(row).take(4).length;
                      pad < 4;
                      pad++
                    )
                      const SizedBox(width: 40, height: 40),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(
            foregroundColor: context.semanticColors.textSecondary,
          ),
          child: const Text('Huỷ'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(widget.initialTag == null ? 'Thêm' : 'Lưu'),
        ),
      ],
    );
  }

  Widget _buildColorSwatch(BuildContext context, Color color) {
    final isSelected = color == _selectedColor;
    final checkColor = AppColors.onColor(color);

    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => setState(() => _selectedColor = color),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: isSelected
              ? Border.all(color: context.colorScheme.onSurface, width: 2.5)
              : null,
        ),
        child: isSelected
            ? Icon(Icons.check, color: checkColor, size: AppIconSize.sm)
            : null,
      ),
    );
  }
}
