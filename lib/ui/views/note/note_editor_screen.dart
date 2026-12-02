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

  @override
  void initState() {
    super.initState();
    _displayTime =
        widget.note?.updatedAt ?? widget.note?.createdAt ?? DateTime.now();
    if (_isEditing) {
      _titleController.text = widget.note!.title;
      _contentController.text = widget.note!.content;
      _selectedTags = List.of(widget.note?.tags ?? []);
    } else {
      _selectedTags = [];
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
      );
    } else {
      // ViewModel tự bỏ qua nếu cả 2 ô đều trống
      widget.viewModel.addNote(
        _titleController.text,
        _contentController.text,
        tags: _selectedTags,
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
            color: context.semanticColors.bodyBackground,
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
                    NoteTagBookmarks(tags: _selectedTags),
                  const Divider(height: 1),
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
                          color: context.semanticColors.textMuted,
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
          color: context.semanticColors.bodyBackground,
          child: SafeArea(
            child: Padding(
              padding: AppInsets.page,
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
