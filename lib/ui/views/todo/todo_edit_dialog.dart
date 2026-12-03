import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/todo.dart';

class TodoEditorDialog extends StatefulWidget {
  // initialDate dùng để ngày mặc định khi người tạo công việc mới
  // initialTodo đối tượng cũ truyền vào nếu nguời dùng đang ở chế độ chỉnh sửa
  final DateTime initialDate;
  final Todo? initialTodo;

  const TodoEditorDialog({
    super.key,
    required this.initialDate,
    this.initialTodo,
  });

  // Hàm hiên thị hộp thoại
  static Future<Map<String, dynamic>?> show(
      BuildContext context, {
        required DateTime initialDate,
        Todo? initialTodo,
      }) {
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => TodoEditorDialog(
        initialDate: initialDate,
        initialTodo: initialTodo,
      ),
    );
  }

  @override
  State<TodoEditorDialog> createState() => _TodoEditorDialogState();
}

class _TodoEditorDialogState extends State<TodoEditorDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _titleCtrl =
        TextEditingController(text: widget.initialTodo?.title ?? '');
    _descCtrl = TextEditingController(
        text: widget.initialTodo?.description ?? '');
    _selectedDate = widget.initialTodo?.dueDate ?? widget.initialDate;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  // Mở bảng chọn ngày tháng năm
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Chọn ngày',
      cancelText: 'Huỷ',
      fieldLabelText: 'Nhập ngày',
      fieldHintText: 'dd/MM/yyyy',
      errorFormatText: 'Định dạng hợp lệ: dd/MM/yyyy',
      errorInvalidText: 'Ngày không hợp lệ',
      calendarDelegate: const _DdMmYyyyCalendarDelegate(),
    );
    if (!mounted || picked == null) return;
    setState(() => _selectedDate = picked);
  }

  void _submit() {
    if (_titleCtrl.text.trim().isEmpty) return;
    Navigator.pop(context, {
      'title': _titleCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'dueDate': _selectedDate,
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialTodo != null;
    return AlertDialog(
      scrollable: true,
      title: Text(isEditing ? 'Chỉnh sửa công việc' : 'Thêm công việc'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleCtrl,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Tiêu đề *',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Mô tả (tùy chọn)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Ngày thực hiện',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_today),
              ),
              child: Text(
                '${_selectedDate.day.toString().padLeft(2, '0')}'
                    '/${_selectedDate.month.toString().padLeft(2, '0')}'
                    '/${_selectedDate.year}',
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Huỷ'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
              backgroundColor: context.colorScheme.primary),
          child: Text(isEditing ? 'Lưu' : 'Thêm'),
        ),
      ],
    );
  }
}

/// Ép showDatePicker hiển thị và parse ngày nhập tay theo chuẩn dd/MM/yyyy
class _DdMmYyyyCalendarDelegate extends GregorianCalendarDelegate {
  const _DdMmYyyyCalendarDelegate();

  static final DateFormat _format = DateFormat('dd/MM/yyyy');

  @override
  String formatCompactDate(
    DateTime date,
    MaterialLocalizations localizations,
  ) {
    return _format.format(date);
  }

  @override
  DateTime? parseCompactDate(
    String? inputString,
    MaterialLocalizations localizations,
  ) {
    if (inputString == null) return null;
    try {
      return _format.parseStrict(inputString);
    } on FormatException {
      return null;
    }
  }

  @override
  String dateHelpText(MaterialLocalizations localizations) => 'dd/MM/yyyy';
}