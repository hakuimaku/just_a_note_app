import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/date_time_ext.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/note_tag_chip.dart';
import 'package:just_a_note_app/ui/views/note/note_tag_sheet.dart';
import 'package:just_a_note_app/ui/views/note/note_color_picker_sheet.dart';

class NoteEditorScreen extends StatefulWidget {
  final NoteViewModel viewModel;
  final TagViewModel tagViewModel;
  final SettingsViewModel settingsViewModel;

  final Note? note; // null là thêm mới, có giá trị là xem/sửa
  const NoteEditorScreen({
    super.key,
    required this.viewModel,
    this.note,
    required this.tagViewModel,
    required this.settingsViewModel,
  });

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  // Dùng để nhảy từ ô tiêu đề xuống ô nội dung khi bấm Enter
  final FocusNode _contentFocusNode = FocusNode();
  bool get _isEditing => widget.note != null;

  late final DateTime _displayTime;
  late List<Tag> _selectedTags;
  late int? _backgroundColor;

  @override
  void initState() {
    super.initState();
    _displayTime =
        widget.note?.updatedAt ?? widget.note?.createdAt ?? DateTime.now();
    if (_isEditing) {
      _titleController.text = widget.note!.title;
      _contentController.text = widget.note!.content;
      _selectedTags = List.of(widget.note?.tags ?? []);
      _backgroundColor = widget.note?.backgroundColor;
    } else {
      _selectedTags = [];
      _backgroundColor = null;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _contentFocusNode.dispose();
    super.dispose();
  }

  void _saveNote() {
    if (_isEditing) {
      widget.viewModel.updateNote(
        widget.note!.id,
        _titleController.text,
        _contentController.text,
        tags: _selectedTags,
        backgroundColor: _backgroundColor,
        clearBackgroundColor: _backgroundColor == null,
      );
    } else {
      // ViewModel tự bỏ qua nếu cả 2 ô đều trống
      widget.viewModel.addNote(
        _titleController.text,
        _contentController.text,
        tags: _selectedTags,
        backgroundColor: _backgroundColor,
      );
    }
  }

  Future<void> _showMoreOptionsSheet() async {
    // Màu nền, bo góc và thanh kéo kế thừa từ `bottomSheetTheme` trong AppTheme.
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              title: const Text('Nhãn'),
              leading: const Icon(Icons.label),
              onTap: () async {
                Navigator.pop(sheetContext);
                final result = await Navigator.push<List<Tag>>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NoteTagSheet(
                      tagViewModel: widget.tagViewModel,
                      initialSelectedTags: _selectedTags,
                    ),
                  ),
                );
                if (!mounted || result == null) return;
                setState(() {
                  _selectedTags = result;
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('Màu nền ghi chú'),
              onTap: () async {
                Navigator.pop(sheetContext);
                final picked = await NoteColorPickerSheet.show(
                  context,
                  selectedColor: _backgroundColor,
                );
                if (!mounted || picked == null) return;
                setState(() {
                  _backgroundColor = picked == -1 ? null : picked;
                });
              },
            ),
            if (_isEditing)
              ListTile(
                title: Text(
                  widget.note!.archivedAt != null ? 'Bỏ lưu trữ' : 'Lưu trữ',
                ),
                leading: Icon(
                  widget.note!.archivedAt != null
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                ),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final isArchived = widget.note!.archivedAt != null;
                  Navigator.pop(sheetContext);

                  if (isArchived) {
                    await widget.viewModel.unarchiveNote(widget.note!.id);
                  } else {
                    await widget.viewModel.archiveNote(widget.note!.id);
                  }

                  if (!mounted) return;
                  Navigator.pop(context);
                  if (!messenger.mounted) return;
                  messenger
                    ..clearSnackBars()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(
                          isArchived
                              ? 'Đã bỏ lưu trữ ghi chú'
                              : 'Đã chuyển ghi chú vào lưu trữ',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bodyColor = _backgroundColor != null
        ? Color(_backgroundColor!)
        : context.semanticColors.bodyBackground;

    // PopScope bắt mọi kiểu thoát màn hình: nút ✓, nút back trên AppBar,
    // nút/cử chỉ back của Android -> chỉ cần lưu ở MỘT chỗ duy nhất
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) _saveNote();
      },
      child: Scaffold(
        appBar: AppBar(
          actions: [
            IconButton(
              icon: const Icon(Icons.check),
              tooltip: 'Lưu',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
        body: Container(
          width: double.infinity,
          height: double.infinity,
          padding: const EdgeInsets.only(top: AppSpacing.md),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: bodyColor,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: AppInsets.editor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Ô tiêu đề không khung: tắt `filled` và cả 3 loại border vì
                  // `inputDecorationTheme` mặc định dùng hộp nền xám bo góc.
                  TextField(
                    controller: _titleController,
                    autofocus: !_isEditing,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) => _contentFocusNode.requestFocus(),
                    style: context.textTheme.headlineSmall,
                    decoration: const InputDecoration(
                      hintText: 'Tiêu đề',
                      filled: false,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                  if (_selectedTags.isNotEmpty)
                    NoteTagChip(tags: _selectedTags),
                  Divider(
                    height: 1,
                    color: _backgroundColor != null
                        ? Colors.black.withValues(alpha: 0.08)
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ListenableBuilder(
                    listenable: Listenable.merge([
                      _contentController,
                      widget.settingsViewModel,
                    ]),
                    builder: (context, child) {
                      final charCount =
                          _contentController.text.characters.length;
                      final showCount =
                          widget.settingsViewModel.settings.showCharacterCount;
                      return Text(
                        showCount
                            ? '${_displayTime.toFullDateTimeString()}  |  $charCount ký tự'
                            : _displayTime.toFullDateTimeString(),
                        style: context.textTheme.bodySmall?.copyWith(
                          color: _backgroundColor != null
                              ? context.semanticColors.textSecondary
                              : context.semanticColors.textMuted,
                        ),
                      );
                    },
                  ),
                  Expanded(
                    child: TextField(
                      controller: _contentController,
                      focusNode: _contentFocusNode,
                      autofocus:
                          _isEditing &&
                          widget.settingsViewModel.settings.autoFocusOnEdit,
                      autocorrect: false,
                      enableSuggestions: false,
                      keyboardType: TextInputType.multiline,
                      expands: true,
                      maxLines: null,
                      textAlignVertical: TextAlignVertical.top,
                      style: context.textTheme.bodyLarge?.copyWith(height: 1.5),
                      decoration: const InputDecoration(
                        hintText: 'Nội dung ghi chú',
                        filled: false,
                        contentPadding: EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: ColoredBox(
          color: bodyColor,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    icon: const Icon(Icons.more_vert_outlined),
                    onPressed: _showMoreOptionsSheet,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
