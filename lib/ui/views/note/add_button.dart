import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_a_note_app/core/note_image_helper.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/note_editor_screen.dart';

class AddButton extends StatefulWidget {
  final NoteViewModel viewModel;
  final TagViewModel tagViewModel;
  final SettingsViewModel settingsViewModel;
  final TodoViewModel? todoViewModel;
  final void Function(Todo? todo)? onOpenTodoScreen;

  const AddButton({
    super.key,
    required this.viewModel,
    required this.tagViewModel,
    required this.settingsViewModel,
    this.todoViewModel,
    this.onOpenTodoScreen,
  });

  @override
  State<AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<AddButton> {
  bool _isExpanded = false;


  // Hàm tạo note bình thường
  void _openNoteEditor({String? initialImagePath}) {
    setState(() => _isExpanded = false);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => NoteEditorScreen(
          viewModel: widget.viewModel,
          initialImagePath: initialImagePath,
          tagViewModel: widget.tagViewModel,
          settingsViewModel: widget.settingsViewModel,
          todoViewModel: widget.todoViewModel,
          onOpenTodoScreen: widget.onOpenTodoScreen,
        ),
      ),
    );
  }

  // Hàm tạo note từ ảnh
  Future<void> _createNoteFromImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 85);
    if (picked == null || !mounted) return;

    final savedPath = await NoteImageHelper.saveImageLocally(picked);
    if (!mounted) return;
    _openNoteEditor(initialImagePath: savedPath);
  }

  void _showImageSourceSheet() {
    setState(() => _isExpanded = false);
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn từ thư viện'),
              onTap: () {
                Navigator.pop(sheetContext);
                _createNoteFromImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Chụp ảnh mới'),
              onTap: () {
                Navigator.pop(sheetContext);
                _createNoteFromImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOption({
    required String label,
    required IconData icon,
    required String heroTag,
    required VoidCallback onPressed,
  }) {
    return FloatingActionButton.small(
      heroTag: heroTag,
      tooltip: label,
      onPressed: onPressed,
      child: Icon(icon),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isExpanded = true),
      onExit: (_) => setState(() => _isExpanded = false),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_isExpanded) ...[
            _buildOption(
              label: 'Ghi chú từ ảnh',
              icon: Icons.image_outlined,
              heroTag: 'add_image_note_fab',
              onPressed: _showImageSourceSheet,
            ),
            const SizedBox(height: AppSpacing.md),
            _buildOption(
              label: 'Ghi chú mới',
              icon: Icons.edit_note_rounded,
              heroTag: 'add_text_note_fab',
              onPressed: () => _openNoteEditor(),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          FloatingActionButton(
            heroTag: 'main_add_fab',
            tooltip: _isExpanded ? 'Đóng' : 'Tạo ghi chú',
            onPressed: () => setState(() => _isExpanded = !_isExpanded),
            child: AnimatedRotation(
              turns: _isExpanded ? 0.125 : 0, // Xoay 45 độ thành dấu X
              duration: const Duration(milliseconds: 200),
              child: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }
}