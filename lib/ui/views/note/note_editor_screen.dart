import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_a_note_app/core/date_time_ext.dart';
import 'package:just_a_note_app/core/note_image_helper.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/services/note_export_service.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/note_tag_chip.dart';
import 'package:just_a_note_app/ui/views/note/note_tag_sheet.dart';
import 'package:just_a_note_app/ui/views/note/note_color_picker_sheet.dart';
import 'package:just_a_note_app/ui/views/todo/todo_actions.dart';
import 'package:just_a_note_app/ui/views/todo/todo_card.dart';
import 'package:just_a_note_app/ui/views/todo/todo_edit_dialog.dart';

class NoteEditorScreen extends StatefulWidget {
  final NoteViewModel viewModel;
  final TagViewModel tagViewModel;
  final SettingsViewModel settingsViewModel;
  final TodoViewModel? todoViewModel;
  final void Function(Todo? todo)? onOpenTodoScreen;
  final NoteExportService? exportService;

  final Note? note; // null là thêm mới, có giá trị là xem/sửa
  final String? initialImagePath;
  const NoteEditorScreen({
    super.key,
    required this.viewModel,
    this.note,
    this.initialImagePath,
    required this.tagViewModel,
    required this.settingsViewModel,
    this.todoViewModel,
    this.onOpenTodoScreen,
    this.exportService,
  });

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  // Dùng để nhảy từ ô tiêu đề xuống ô nội dung khi bấm Enter
  final FocusNode _contentFocusNode = FocusNode();
  final ValueNotifier<List<Todo>> _noteTodosNotifier = ValueNotifier(const []);

  String? _noteId;
  int _todoLoadSeq = 0;
  bool _isExporting = false;

  bool get _isEditing => _noteId != null;

  late final DateTime _displayTime;
  late List<Tag> _selectedTags;
  late int? _backgroundColor;
  late bool _isPinned;
  String? _imagePath;

  @override
  void initState() {
    super.initState();
    _noteId = widget.note?.id;
    _displayTime =
        widget.note?.updatedAt ?? widget.note?.createdAt ?? DateTime.now();
    _isPinned = widget.note?.isPinned ?? false;
    _imagePath = widget.note?.imagePath ?? widget.initialImagePath;
    if (widget.note != null) {
      _titleController.text = widget.note!.title;
      _contentController.text = widget.note!.content;
      _selectedTags = List.of(widget.note?.tags ?? []);
      _backgroundColor = widget.note?.backgroundColor;
    } else {
      _selectedTags = [];
      _backgroundColor = null;
    }
    widget.todoViewModel?.addListener(_onTodosChanged);
    if (_noteId != null) {
      _loadNoteTodos();
    }
  }

  @override
  void dispose() {
    widget.todoViewModel?.removeListener(_onTodosChanged);
    _noteTodosNotifier.dispose();
    _titleController.dispose();
    _contentController.dispose();
    _contentFocusNode.dispose();
    super.dispose();
  }

  void _onTodosChanged() {
    if (_noteId != null) {
      _loadNoteTodos();
    }
  }

  Future<void> _loadNoteTodos() async {
    final todoVm = widget.todoViewModel;
    final noteId = _noteId;
    if (todoVm == null || noteId == null) return;
    final seq = ++_todoLoadSeq;
    final todos = await todoVm.getTodosByNoteId(noteId);
    if (!mounted || seq != _todoLoadSeq) return;
    _noteTodosNotifier.value = todos;
  }

  String _currentNoteDisplayTitle() {
    final title = _titleController.text.trim();
    if (title.isNotEmpty) return title;
    final firstLine = _contentController.text
        .split('\n')
        .map((line) => line.trim())
        .firstWhere((line) => line.isNotEmpty, orElse: () => '');
    return firstLine.isNotEmpty ? firstLine : 'Ghi chú không tiêu đề';
  }

  // Đảm bảo Note đã tồn tại trong SQLite trước khi gắn khóa ngoại todos.noteId
  Future<String?> _ensureNoteSaved() async {
    if (_noteId != null) return _noteId;
    final created = await widget.viewModel.addNote(
      _titleController.text,
      _contentController.text,
      tags: _selectedTags,
      backgroundColor: _backgroundColor,
      isPinned: _isPinned,
      imagePath: _imagePath,
    );
    if (!mounted) return null;
    if (created == null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Nhập tiêu đề hoặc nội dung ghi chú trước khi thêm công việc.',
            ),
            duration: Duration(seconds: 2),
          ),
        );
      return null;
    }
    setState(() => _noteId = created.id);
    return created.id;
  }

  Future<void> _addTodoForNote() async {
    final todoVm = widget.todoViewModel;
    if (todoVm == null) return;
    final noteId = await _ensureNoteSaved();
    if (!mounted || noteId == null) return;

    final result = await TodoEditorDialog.show(
      context,
      initialDate: DateTime.now(),
      initialNoteId: noteId,
      lockedNoteTitle: _currentNoteDisplayTitle(),
      noteColorScheme: _colorScheme,
    );
    if (!mounted || result == null) return;

    await todoVm.addTodo(
      title: result.title,
      description: result.description,
      dueDate: result.startDate,
      endDate: result.endDate,
      startTime: result.startTime,
      endTime: result.endTime,
      noteId: noteId,
      reminderMinutes: result.reminderMinutes,
    );
  }

  Future<void> _editTodoFromNote(Todo todo) async {
    final todoVm = widget.todoViewModel;
    if (todoVm == null) return;
    final result = await TodoEditorDialog.show(
      context,
      initialDate: todo.dueDate,
      initialTodo: todo,
      availableNotes: widget.viewModel.notes,
      noteColorScheme: _colorScheme,
    );
    if (!mounted || result == null) return;

    await todoVm.updateTodo(
      todo,
      title: result.title,
      description: result.description,
      dueDate: result.startDate,
      endDate: result.endDate,
      startTime: result.startTime,
      clearStartTime: result.startTime == null,
      endTime: result.endTime,
      clearEndTime: result.endTime == null,
      noteId: result.noteId,
      clearNoteId: result.noteId == null,
      reminderMinutes: result.reminderMinutes,
    );
  }

  Future<void> _deleteTodoFromNote(BuildContext modalContext, Todo todo) async {
    final todoVm = widget.todoViewModel;
    if (todoVm == null) return;
    final confirmed = await confirmDeleteTodo(modalContext, todo);
    if (!mounted || !confirmed) return;
    await todoVm.deleteTodo(todo);
  }

  void _openInTodoScreen(BuildContext sheetContext, Todo? targetTodo) {
    final onOpen = widget.onOpenTodoScreen;
    if (onOpen == null) return;
    Navigator.pop(sheetContext);
    Navigator.pop(context);
    onOpen(targetTodo);
  }

  NoteColorScheme? get _colorScheme => AppColors.noteSchemeOf(_backgroundColor);

  ThemeData _noteTheme(BuildContext ctx) =>
      AppTheme.forNoteScheme(Theme.of(ctx), _colorScheme);

  Color _resolveBodyColor(BuildContext context) {
    return _colorScheme?.base ?? context.semanticColors.bodyBackground;
  }

  void _showNoteTodosSheet() {
    final todoVm = widget.todoViewModel;
    if (todoVm == null) return;
    final scheme = _colorScheme;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: scheme?.surface ?? context.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) {
        final primary =
            _colorScheme?.accent ?? sheetContext.colorScheme.primary;
        final semantic = sheetContext.semanticColors;

        return Theme(
          data: _noteTheme(sheetContext),
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.72,
              ),
              child: ValueListenableBuilder<List<Todo>>(
                valueListenable: _noteTodosNotifier,
                builder: (context, todos, _) {
                  final doneCount = todos.where((t) => t.isDone).length;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          0,
                          AppSpacing.lg,
                          AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                todos.isEmpty
                                    ? 'Việc cần làm'
                                    : 'Việc cần làm ($doneCount/${todos.length})',
                                style: context.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (widget.onOpenTodoScreen != null) ...[
                              IconButton.outlined(
                                icon: const Icon(Icons.calendar_month_rounded),
                                style: IconButton.styleFrom(
                                  foregroundColor: scheme?.accent ?? primary,
                                  side: BorderSide(
                                    color: scheme?.border ?? semantic.border,
                                  ),
                                ),
                                tooltip: 'Mở màn hình To-do',
                                onPressed: () => _openInTodoScreen(
                                  sheetContext,
                                  todos.isNotEmpty ? todos.first : null,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                            ],
                            IconButton.filled(
                              icon: const Icon(Icons.add),
                              style: IconButton.styleFrom(
                                backgroundColor: scheme?.accent ?? primary,
                                foregroundColor: context.colorScheme.onPrimary,
                              ),
                              tooltip: 'Thêm công việc',
                              onPressed: _addTodoForNote,
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: scheme?.border),
                      if (todos.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.xxxl),
                          child: Text(
                            'Chưa có công việc nào cho ghi chú này.\nBấm + để thêm mới.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: semantic.textMuted),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.builder(
                            shrinkWrap: true,
                            padding: AppInsets.page,
                            itemCount: todos.length,
                            itemBuilder: (_, index) {
                              final todo = todos[index];
                              return TodoCard(
                                todo: todo,
                                showSingleDayDate: true,
                                onFocusInCalendar:
                                    widget.onOpenTodoScreen != null
                                    ? () =>
                                          _openInTodoScreen(sheetContext, todo)
                                    : null,
                                onToggleDone: () => toggleTodoWithFeedback(
                                  context,
                                  todoVm,
                                  todo,
                                ),
                                onEdit: () => _editTodoFromNote(todo),
                                onDelete: () =>
                                    _deleteTodoFromNote(sheetContext, todo),
                              );
                            },
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 85);
    if (picked == null || !mounted) return;

    final savedPath = await NoteImageHelper.saveImageLocally(picked);
    if (!mounted) return;
    setState(() {
      _imagePath = savedPath;
    });
  }

  void _showImageSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _colorScheme?.surface,
      builder: (sheetContext) => Theme(
        data: _noteTheme(sheetContext),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Chọn từ thư viện'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Chụp ảnh mới'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openImageViewer(String imagePath) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, constraints) => InteractiveViewer(
                      minScale: 1,
                      maxScale: 4,
                      child: Image.file(
                        File(imagePath),
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Center(
                          child: Icon(
                            Icons.broken_image,
                            color: AppColors.onDark,
                            size: AppIconSize.lg,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: AppSpacing.md,
                  right: AppSpacing.md,
                  child: Material(
                    color: Colors.black54,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Đóng ảnh',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                      color: AppColors.onDark,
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

  void _saveNote() {
    if (_noteId != null) {
      widget.viewModel.updateNote(
        _noteId!,
        _titleController.text,
        _contentController.text,
        tags: _selectedTags,
        backgroundColor: _backgroundColor,
        clearBackgroundColor: _backgroundColor == null,
        isPinned: _isPinned,
        imagePath: _imagePath,
        clearImagePath: _imagePath == null,
      );
    } else {
      // ViewModel tự bỏ qua nếu cả 2 ô đều trống
      widget.viewModel.addNote(
        _titleController.text,
        _contentController.text,
        tags: _selectedTags,
        backgroundColor: _backgroundColor,
        isPinned: _isPinned,
        imagePath: _imagePath,
      );
    }
  }

  Future<ExportConflictStrategy?> _showExportConflictDialog({
    required String fileName,
    required String destinationLabel,
  }) {
    return showDialog<ExportConflictStrategy>(
      context: context,
      builder: (dialogContext) => Theme(
        data: _noteTheme(dialogContext),
        child: AlertDialog(
          title: Text(
            'File đã tồn tại',
            style: dialogContext.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Text(
            'File "$fileName" đã có trong $destinationLabel. Bạn muốn ghi đè hay tự tạo tên mới?',
            style: dialogContext.textTheme.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, ExportConflictStrategy.rename),
              child: const Text('Tạo tên mới'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                ExportConflictStrategy.overwrite,
              ),
              style: TextButton.styleFrom(
                foregroundColor: dialogContext.colorScheme.error,
              ),
              child: const Text('Ghi đè'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportNoteToTxt() async {
    if (_isExporting) return;
    final title = _titleController.text;
    final content = _contentController.text;
    final messenger = ScaffoldMessenger.of(context);

    if (title.trim().isEmpty && content.trim().isEmpty) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Nhập tiêu đề hoặc nội dung ghi chú trước khi xuất.',
            ),
            duration: Duration(seconds: 2),
          ),
        );
      return;
    }

    _isExporting = true;
    try {
      final settings = widget.settingsViewModel.settings;
      final service = widget.exportService ?? NoteExportService();

      var result = await service.exportNote(
        title: title,
        content: content,
        directoryUri: settings.exportPath,
        directoryLabel: settings.exportPathLabel,
        conflictStrategy: ExportConflictStrategy.ask,
      );

      if (result.status == NoteExportStatus.exists) {
        if (!mounted) return;
        final choice = await _showExportConflictDialog(
          fileName: result.fileName,
          destinationLabel: result.destinationLabel,
        );
        if (!mounted || choice == null) return;

        result = await service.exportNote(
          title: title,
          content: content,
          directoryUri: settings.exportPath,
          directoryLabel: settings.exportPathLabel,
          conflictStrategy: choice,
          overrideFileName: result.fileName,
        );
      }

      if (!messenger.mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Đã xuất "${result.fileName}" vào ${result.destinationLabel}',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
    } on NoteExportException catch (e) {
      if (!messenger.mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(e.message),
            duration: const Duration(seconds: 3),
          ),
        );
    } finally {
      _isExporting = false;
    }
  }

  Future<void> _showMoreOptionsSheet() async {
    final scheme = _colorScheme;
    // Màu nền, bo góc và thanh kéo kế thừa từ `bottomSheetTheme` trong AppTheme.
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: scheme?.surface,
      builder: (sheetContext) => Theme(
        data: _noteTheme(sheetContext),
        child: SafeArea(
          child: SingleChildScrollView(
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
                leading: Icon(
                  Icons.push_pin,
                  color: _isPinned
                      ? (scheme?.accent ?? sheetContext.colorScheme.primary)
                      : sheetContext.semanticColors.textMuted,
                ),
                title: Text(_isPinned ? 'Bỏ ghim ghi chú' : 'Ghim ghi chú'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  setState(() {
                    _isPinned = !_isPinned;
                  });
                  if (_noteId != null) {
                    _saveNote();
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.image),
                title: Text(_imagePath == null ? 'Thêm ảnh' : 'Đổi ảnh'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showImageSourceSheet();
                },
              ),
              ListTile(
                leading: const Icon(Icons.palette),
                title: const Text('Màu nền ghi chú'),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final picked = await NoteColorPickerSheet.show(
                    context,
                    selectedColor: _backgroundColor,
                    backgroundColor: _colorScheme?.surface,
                  );
                  if (!mounted || picked == null) return;
                  setState(() {
                    _backgroundColor = picked == -1 ? null : picked;
                  });
                },
              ),
              ListTile(
                leading: const Icon(Icons.download),
                title: const Text('Xuất'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _exportNoteToTxt();
                },
              ),
              if (_isEditing && widget.note != null)
                ListTile(
                  title: Text(
                    widget.note!.archivedAt != null ? 'Bỏ lưu trữ' : 'Lưu trữ',
                  ),
                  leading: Icon(
                    widget.note!.archivedAt != null
                        ? Icons.unarchive
                        : Icons.archive,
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = _colorScheme;
    final bodyColor = _resolveBodyColor(context);

    // PopScope bắt mọi kiểu thoát màn hình: nút ✓, nút back trên AppBar,
    // nút/cử chỉ back của Android -> chỉ cần lưu ở MỘT chỗ duy nhất
    return Theme(
      data: _noteTheme(context),
      child: Builder(
        builder: (context) => PopScope(
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) _saveNote();
          },
          child: Scaffold(
            backgroundColor: scheme?.chrome,
            appBar: AppBar(
              backgroundColor: scheme?.chrome,
              actions: [
                IconButton(
                  icon: const Icon(Icons.push_pin),
                  color: _isPinned
                      ? context.colorScheme.primary
                      : context.semanticColors.textMuted,
                  tooltip: _isPinned ? 'Bỏ ghim' : 'Ghim ghi chú',
                  onPressed: () {
                    setState(() {
                      _isPinned = !_isPinned;
                    });
                  },
                ),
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
              padding: _imagePath != null
                  ? EdgeInsets.zero
                  : const EdgeInsets.only(top: AppSpacing.md),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: bodyColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xl),
                ),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_imagePath != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          AppSpacing.xl,
                          AppSpacing.xl,
                          AppSpacing.md,
                        ),
                        child: Stack(
                          children: [
                            GestureDetector(
                              key: const ValueKey('note_image_preview'),
                              onTap: () => _openImageViewer(_imagePath!),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.lg,
                                ),
                                child: Image.file(
                                  File(_imagePath!),
                                  width: double.infinity,
                                  height: 220,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    height: 120,
                                    color: context.semanticColors.subtleSurface,
                                    alignment: Alignment.center,
                                    child: const Icon(Icons.broken_image),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: AppSpacing.sm,
                              right: AppSpacing.sm,
                              child: Material(
                                color: Colors.black54,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () {
                                    setState(() {
                                      _imagePath = null;
                                    });
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.all(AppSpacing.xs),
                                    child: Icon(
                                      Icons.close,
                                      size: AppIconSize.sm,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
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
                              onSubmitted: (_) =>
                                  _contentFocusNode.requestFocus(),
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
                            Divider(height: 1, color: scheme?.border),
                            const SizedBox(height: AppSpacing.md),
                            ListenableBuilder(
                              listenable: Listenable.merge([
                                _contentController,
                                widget.settingsViewModel,
                              ]),
                              builder: (context, child) {
                                final charCount =
                                    _contentController.text.characters.length;
                                final showCount = widget
                                    .settingsViewModel
                                    .settings
                                    .showCharacterCount;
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
                                    widget
                                        .settingsViewModel
                                        .settings
                                        .autoFocusOnEdit,
                                autocorrect: false,
                                enableSuggestions: false,
                                keyboardType: TextInputType.multiline,
                                expands: true,
                                maxLines: null,
                                textAlignVertical: TextAlignVertical.top,
                                style: context.textTheme.bodyLarge?.copyWith(
                                  height: 1.5,
                                ),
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
                  ],
                ),
              ),
            ),
            bottomNavigationBar: ColoredBox(
              color: bodyColor,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      if (widget.todoViewModel != null)
                        Expanded(
                          child: ValueListenableBuilder<List<Todo>>(
                            valueListenable: _noteTodosNotifier,
                            builder: (context, todos, _) {
                              final primary = context.colorScheme.primary;
                              final semantic = context.semanticColors;
                              final doneCount = todos
                                  .where((t) => t.isDone)
                                  .length;
                              final overdueCount = todos
                                  .where((t) => t.isOverdue())
                                  .length;
                              final hasTodos = todos.isNotEmpty;

                              return InkWell(
                                onTap: _showNoteTodosSheet,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.sm,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        scheme?.surface ??
                                        semantic.subtleSurface,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                    border: Border.all(
                                      color: overdueCount > 0
                                          ? semantic.danger.withAlpha(110)
                                          : (scheme?.border ?? semantic.border),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.checklist_rounded,
                                        size: AppIconSize.sm,
                                        color: hasTodos
                                            ? (scheme?.accent ?? primary)
                                            : semantic.textSecondary,
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: Text.rich(
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          TextSpan(
                                            style: TextStyle(
                                              fontSize: AppTypography.bodySmall,
                                              fontWeight: hasTodos
                                                  ? FontWeight.w600
                                                  : FontWeight.normal,
                                              color: hasTodos
                                                  ? AppColors.textPrimary
                                                  : semantic.textSecondary,
                                            ),
                                            children: [
                                              TextSpan(
                                                text: hasTodos
                                                    ? 'Việc cần làm ($doneCount/${todos.length})'
                                                    : 'Việc cần làm',
                                              ),
                                              if (overdueCount > 0)
                                                TextSpan(
                                                  text:
                                                      ' • $overdueCount quá hạn',
                                                  style: TextStyle(
                                                    color: semantic.danger,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.keyboard_arrow_up_rounded,
                                        size: AppIconSize.md,
                                        color: semantic.textSecondary,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        )
                      else
                        const Spacer(),
                      if (widget.todoViewModel != null) ...[
                        const SizedBox(width: AppSpacing.xs),
                        IconButton(
                          icon: const Icon(Icons.add_task_rounded),
                          tooltip: 'Thêm công việc',
                          onPressed: _addTodoForNote,
                        ),
                      ],
                      IconButton(
                        icon: const Icon(Icons.more_vert),
                        onPressed: _showMoreOptionsSheet,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
