import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:intl/intl.dart';

import '../../../core/theme.dart';

class NoteEditorScreen extends StatefulWidget {
  final NoteViewModel viewModel;
  const NoteEditorScreen({super.key, required this.viewModel});
  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  //Định dạng ngày giờ tạo mới
  static final DateFormat _editorDateFormat = DateFormat('dd/MM/yyyy, HH:mm');
  // Lưu mốc giờ lúc mở màn hình (sau này làm Update thì lấy note.updatedAt ?? note.createdAt)
  final DateTime _createdAt = DateTime.now();
  // Controller giữ chữ người dùng gõ vào mỗi ô
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  // Dùng để nhảy từ ô tiêu đề xuống ô nội dung khi bấm Enter
  final FocusNode _contentFocusNode = FocusNode();
  // Controller và FocusNode phải dispose để tránh memory leak
  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _contentFocusNode.dispose();
    super.dispose();
  }

  void _saveNote() {
    // ViewModel tự bỏ qua nếu cả 2 ô đều trống
    widget.viewModel.addNote(_titleController.text, _contentController.text);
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
                  autofocus: true, // Mở màn hình là bàn phím bật lên luôn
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
                const Divider(
                  height: 16,
                  thickness: 1,
                  color: Theme.borderColor,
                ),
                // Dòng thông tin phụ: Ngày giờ | Số ký tự nội dung
                ListenableBuilder(
                  listenable: _contentController,
                  builder: (context, child) {
                    final charCount = _contentController.text.characters.length;
                    return Text(
                      '${_editorDateFormat.format(_createdAt)}  |  $charCount ký tự',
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
                    autocorrect: false, //Không tự sửa tiếng Việt sang tiếng Anh
                    enableSuggestions:
                        false, //Tránh thanh gợi ý làm đứt mạch ghép dấu
                    keyboardType: TextInputType
                        .multiline, // Bàn phím nhập nhiều dòng (có phím Enter xuống dòng)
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
      ),
    );
  }
}
