import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';

import '../../../core/theme.dart';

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
  Color _selectedColor = Theme.tagColors.first;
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
        _errorText = "Vui lòng nhập tên nhãn";
      });
      return;
    }
    final isDuplicate = widget.existingNames.any(
      (existing) => existing.trim().toLowerCase() == name.toLowerCase(),
    );
    if (isDuplicate) {
      setState(() => _errorText = "Nhãn này đã tồn tại");
      return;
    }

    Navigator.pop(context, (name: name, color: _selectedColor));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Theme.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadiusGeometry.circular(Theme.cardRadius),
      ),
      title: Row(
        children: [
          const Icon(Icons.label, color: Theme.primaryColor),
          const SizedBox(width: 8),
          Text(
            widget.initialTag == null ? "Thêm nhãn mới" : "Chỉnh sửa nhãn",
            style: const TextStyle(
              fontSize: Theme.fontSize,
              fontWeight: FontWeight.bold,
              color: Theme.foregroundColor,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ô nhập tag name
          TextField(
            controller: _nameController,
            autofocus: false,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_errorText != null) {
                setState(() {
                  return _errorText = null;
                });
              }
            },
            decoration: InputDecoration(
              hintText: "Tên nhãn",
              hintStyle: const TextStyle(color: Theme.hintColor),
              errorText: _errorText,
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          // 8 ô màu để chọn tag color
          Column(
            children: [
              for (int row = 0; row < Theme.tagColors.length; row += 4) ...[
                if (row > 0) const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: Theme.tagColors.skip(row).take(4).map((color) {
                    final isSelected = color == _selectedColor;
                    final checkColor = color.computeLuminance() > 0.5
                        ? Theme.foregroundColor
                        : Theme.backgroundColor;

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
                              ? Border.all(
                                  color: Theme.foregroundColor,
                                  width: 2.5,
                                )
                              : null,
                        ),
                        child: isSelected
                            ? Icon(Icons.check, color: checkColor, size: 18)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            "Huỷ",
            style: TextStyle(
              fontSize: Theme.fontSizeSmall,
              color: Theme.hintColor,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.primaryColor,
            foregroundColor: Theme.backgroundColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadiusGeometry.circular(8),
            ),
          ),
          child: Text(
            widget.initialTag == null ? "Thêm" : "Lưu",
            style: const TextStyle(fontSize: Theme.fontSizeSmall),
          ),
        ),
      ],
    );
  }
}
