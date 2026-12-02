import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';

import '../../../core/date_time_ext.dart';

import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/note_tag_chip.dart';
import 'package:just_a_note_app/ui/views/note/note_tag_sheet.dart';

import '../../../core/theme.dart';
import '../../../models/note.dart';

class NoteEditorScreen extends StatefulWidget {
  final NoteViewModel viewModel;
  final TagViewModel tagViewModel;
  final SettingsViewModel settingsViewModel;

  final Note? note; //null là thêm mới, có giá trị là xem/sửa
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
  // Controller giữ chữ người dùng gõ vào mỗi ô
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  // Dùng để nhảy từ ô tiêu đề xuống ô nội dung khi bấm Enter
  final FocusNode _contentFocusNode = FocusNode();
  // Kiểm tra đang ở chế độ Sửa hay Thêm mới
  bool get _isEditing => widget.note != null;

  late final DateTime _displayTime;

  // Danh sách tag được chọn, dùng để truyền vào NoteTagSheet khi mở màn hình chọn tag
  late List<Tag> _selectedTags;
  @override
  void initState() {
    super.initState();
    // Nếu đang sửa thì lấy giờ sửa/tạo của note đó, nếu thêm mới thì lấy giờ hiện tại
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

  // Controller và FocusNode phải dispose để tránh memory leak
  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _contentFocusNode.dispose();
    super.dispose();
  }

  void _saveNote() {
    if (_isEditing) {
      // Cập nhật ghi chú cũ (giữ nguyên danh sách tags hiện có của note)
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
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              title: const Text("Nhãn"),
              leading: Icon(Icons.label),
              onTap: () async {
                // Đóng modal
                Navigator.pop(sheetContext);
                // Mở screen tag sheet, tích chọn, gửi về list tag đã chọn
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
      backgroundColor: Theme.backgroundColor,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(Theme.cardRadius),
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
          backgroundColor: Theme.backgroundColor,
          foregroundColor: Theme.foregroundColor,
          elevation: 0,
          scrolledUnderElevation:
              0, // Không đổi màu AppBar khi cuộn (Material 3)
          actions: [
            IconButton(
              icon: const Icon(Icons.check),
              tooltip: 'Lưu',
              // Chỉ cần pop, PopScope ở trên sẽ lo việc lưu
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: Theme.editorPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ----- Ô TIÊU ĐỀ -----
                TextField(
                  controller: _titleController,
                  autofocus:
                      !_isEditing, // Chỉ tự bật bàn phím ở tiêu đề khi tạo mới
                  autocorrect: false, //Không tự sửa tiếng Việt sang tiếng Anh
                  enableSuggestions:
                      false, //Tránh thanh gợi ý làm đứt mạch ghép dấu
                  textInputAction: TextInputAction.next, // Phím Enter -> "Tiếp"
                  onSubmitted: (_) => _contentFocusNode.requestFocus(),
                  style: const TextStyle(
                    fontSize: Theme.fontSizeAppTitle,
                    fontWeight: FontWeight.bold,
                    color: Theme.foregroundColor,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Tiêu đề',
                    hintStyle: TextStyle(color: Theme.hintColor),
                    border: InputBorder.none,
                  ),
                ),
                // ----- Ô HIỆN TAG -----
                if (_selectedTags.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _selectedTags
                        .map((tag) => NoteTagChip(tag: tag))
                        .toList(),
                  ),
                ],
                const Divider(
                  height: 16,
                  thickness: 1,
                  color: Theme.borderColor,
                ),
                // Dòng thông tin phụ: Ngày giờ | Số ký tự nội dung
                ListenableBuilder(
                  listenable: Listenable.merge([
                    _contentController,
                    widget.settingsViewModel,
                  ]),
                  builder: (context, child) {
                    final charCount = _contentController.text.characters.length;
                    final showCount =
                        widget.settingsViewModel.settings.showCharacterCount;
                    return Text(
                      showCount
                          ? '${_displayTime.toFullDateTimeString()}  |  $charCount ký tự'
                          : _displayTime.toFullDateTimeString(),
                      style: const TextStyle(
                        fontSize: Theme
                            .fontSizeCaption, // 12.0 đã có sẵn trong Theme!
                        color: Theme.hintColor,
                      ),
                    );
                  },
                ),
                // ----- Ô NỘI DUNG -----
                // Expanded + expands: true -> ô nội dung chiếm hết phần còn lại,
                // bấm vào bất kỳ đâu trong vùng trống cũng gõ được
                Expanded(
                  child: TextField(
                    controller: _contentController,
                    focusNode: _contentFocusNode,
                    autofocus:
                        _isEditing &&
                        widget.settingsViewModel.settings.autoFocusOnEdit, // Khi mở ghi chú cũ và bật cài đặt -> nhảy thẳng vào nội dung
                    autocorrect: false, //Không tự sửa tiếng Việt sang tiếng Anh
                    enableSuggestions:
                        false, //Tránh thanh gợi ý làm đứt mạch ghép dấu
                    keyboardType: TextInputType.multiline, // Bàn phím nhập nhiều dòng (có phím Enter xuống dòng)
                    expands: true,
                    maxLines: null, // Bắt buộc là null khi dùng expands: true
                    textAlignVertical:
                        TextAlignVertical.top, // Chữ bắt đầu từ trên
                    style: const TextStyle(
                      fontSize: Theme.fontSize,
                      height: 1.5, // Giãn dòng cho dễ đọc
                      color: Theme.foregroundColor,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Nội dung ghi chú',
                      hintStyle: TextStyle(color: Theme.hintColor),
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Nút 3 chấm ở góc phải, bấm vào là mở 1 list các option thêm
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: Theme.defaultPadding,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: Icon(Icons.more_vert_outlined),
                  onPressed: () => _showMoreOptionsSheet(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
