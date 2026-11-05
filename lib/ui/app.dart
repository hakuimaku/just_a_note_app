import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/views/add_button.dart';
import 'package:just_a_note_app/ui/views/list_note_widget.dart';

import '../core/theme.dart';

// Này là screen đầu tiên khi mới mở app

class NoteApp extends StatefulWidget {
  const NoteApp({super.key});

  @override
  State<NoteApp> createState() => _NoteAppState();
}

class _NoteAppState extends State<NoteApp> {
  late final NoteViewModel _viewModel;

  // Khởi tạo view model khi widget được tạo
  @override
  void initState() {
    super.initState();
    _viewModel = NoteViewModel();
  }

  // Giải phóng view model khi widget bị hủy
  // Tránh memory leak khi view model vẫn còn lắng nghe các thay đổi
  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Just a Note App"),
        backgroundColor: Theme.primaryColor,
        foregroundColor: Theme.backgroundColor,
      ),
      body: ListNoteWidget(viewModel: _viewModel),
      floatingActionButton: AddButton(viewModel: _viewModel),
    );
  }
}
