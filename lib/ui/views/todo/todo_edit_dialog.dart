import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/services/todo_notification_service.dart';
import 'package:just_a_note_app/ui/views/todo/todo_actions.dart';

class TodoEditorResult {
  final String title;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final String? startTime;
  final String? endTime;
  final String? noteId;
  final List<int> reminderMinutes;

  const TodoEditorResult({
    required this.title,
    this.description = '',
    required this.startDate,
    required this.endDate,
    this.startTime,
    this.endTime,
    this.noteId,
    this.reminderMinutes = const [],
  });
}

class TodoEditorDialog extends StatefulWidget {
  // initialDate: ngày mặc định khi tạo mới; initialTodo != null: chế độ chỉnh sửa
  final DateTime initialDate;
  final Todo? initialTodo;
  final List<Note>? availableNotes;
  final String? initialNoteId;
  final String? lockedNoteTitle;

  const TodoEditorDialog({
    super.key,
    required this.initialDate,
    this.initialTodo,
    this.availableNotes,
    this.initialNoteId,
    this.lockedNoteTitle,
  });

  static Future<TodoEditorResult?> show(
    BuildContext context, {
    required DateTime initialDate,
    Todo? initialTodo,
    List<Note>? availableNotes,
    String? initialNoteId,
    String? lockedNoteTitle,
    NoteColorScheme? noteColorScheme,
  }) {
    return showModalBottomSheet<TodoEditorResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: noteColorScheme?.surface ?? context.colorScheme.surface,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) => Theme(
        data: AppTheme.forNoteScheme(Theme.of(sheetContext), noteColorScheme),
        child: _KeyboardInsetPadding(
          child: TodoEditorDialog(
            initialDate: initialDate,
            initialTodo: initialTodo,
            availableNotes: availableNotes,
            initialNoteId: initialNoteId,
            lockedNoteTitle: lockedNoteTitle,
          ),
        ),
      ),
    );
  }

  @override
  State<TodoEditorDialog> createState() => _TodoEditorDialogState();
}

class _TodoEditorDialogState extends State<TodoEditorDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late DateTime _startDate;
  late DateTime _endDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  String? _selectedNoteId;
  late List<int> _reminderMinutes;
  String? _validationError;

  bool get _hasEndDate => _endDate != _startDate;
  bool get _hasTime => _startTime != null || _endTime != null;

  @override
  void initState() {
    super.initState();
    final todo = widget.initialTodo;
    _titleCtrl = TextEditingController(text: todo?.title ?? '');
    _descCtrl = TextEditingController(text: todo?.description ?? '');
    final initialStart = todo?.dueDate ?? widget.initialDate;
    final initialEnd = todo?.endDate ?? initialStart;
    _startDate = DateTime(
      initialStart.year,
      initialStart.month,
      initialStart.day,
    );
    _endDate = DateTime(initialEnd.year, initialEnd.month, initialEnd.day);
    _startTime = _parseTime(todo?.startTime);
    _endTime = _parseTime(todo?.endTime);
    _selectedNoteId = todo?.noteId ?? widget.initialNoteId;
    _reminderMinutes = List.of(todo?.reminderMinutes ?? const [])..sort();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  TimeOfDay? _parseTime(String? raw) {
    if (raw == null || !raw.contains(':')) return null;
    final parts = raw.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';

  String _formatShortDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}';

  String _dateChipLabel() {
    if (!_hasEndDate) return _formatDate(_startDate);
    return '${_formatShortDate(_startDate)} → ${_formatShortDate(_endDate)}';
  }

  String _timeChipLabel() {
    if (_startTime != null && _endTime != null) {
      return '${_formatTime(_startTime!)} - ${_formatTime(_endTime!)}';
    }
    if (_startTime != null) return _formatTime(_startTime!);
    if (_endTime != null) return 'Đến ${_formatTime(_endTime!)}';
    return 'Giờ';
  }

  String _noteChipLabel() {
    if (widget.lockedNoteTitle != null) return widget.lockedNoteTitle!;
    final noteId = _selectedNoteId;
    if (noteId == null) return 'Ghi chú';
    final notes = widget.availableNotes;
    if (notes != null) {
      for (final note in notes) {
        if (note.id == noteId) return noteDisplayTitle(note);
      }
    }
    return 'Ghi chú đã gắn';
  }

  Future<void> _openNotePickerDialog() async {
    final notes = widget.availableNotes ?? const <Note>[];
    final picked = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: context.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) {
        final primary = sheetContext.colorScheme.primary;
        final semantic = sheetContext.semanticColors;
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.6,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    'Gắn vào ghi chú',
                    style: sheetContext.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Divider(height: 1),
                if (notes.isEmpty)
                  Padding(
                    padding: AppInsets.page,
                    child: Text(
                      'Chưa có ghi chú nào để gắn.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: semantic.textMuted),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: notes.length,
                      itemBuilder: (_, index) {
                        final note = notes[index];
                        final isSelected = note.id == _selectedNoteId;
                        return ListTile(
                          leading: Icon(
                            Icons.description,
                            color: isSelected
                                ? primary
                                : semantic.textSecondary,
                          ),
                          title: Text(
                            noteDisplayTitle(note),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                              color: isSelected ? primary : null,
                            ),
                          ),
                          trailing: isSelected
                              ? Icon(Icons.check_rounded, color: primary)
                              : null,
                          onTap: () => Navigator.pop(sheetContext, note.id),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || picked == null) return;
    setState(() => _selectedNoteId = picked);
  }

  Future<DateTime?> _showSingleDatePicker({
    required DateTime initialDate,
    required DateTime firstDate,
    required String helpText,
  }) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(2100),
      helpText: helpText,
      cancelText: 'Huỷ',
      fieldLabelText: 'Nhập ngày',
      fieldHintText: 'dd/MM/yyyy',
      errorFormatText: 'Định dạng hợp lệ: dd/MM/yyyy',
      errorInvalidText: 'Ngày không hợp lệ',
      calendarDelegate: const _DdMmYyyyCalendarDelegate(),
    );
  }

  Future<void> _openDateRangeDialog() async {
    var tempStart = _startDate;
    var tempEnd = _endDate;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final hasRange = tempEnd != tempStart;
            return AlertDialog(
              title: const Text('Chọn ngày'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today_rounded, size: 20),
                    title: const Text('Ngày bắt đầu'),
                    subtitle: Text(_formatDate(tempStart)),
                    onTap: () async {
                      final picked = await _showSingleDatePicker(
                        initialDate: tempStart,
                        firstDate: DateTime(2020),
                        helpText: 'Chọn ngày bắt đầu',
                      );
                      if (picked == null) return;
                      final norm = DateTime(
                        picked.year,
                        picked.month,
                        picked.day,
                      );
                      setDialogState(() {
                        // Nếu đang là việc 1 ngày thì dời luôn endDate theo startDate mới để giữ nguyên dạng 1 ngày
                        final wasSingle = tempEnd == tempStart;
                        tempStart = norm;
                        if (wasSingle || tempEnd.isBefore(tempStart)) {
                          tempEnd = tempStart;
                        }
                      });
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.date_range_rounded, size: 20),
                    title: const Text('Ngày kết thúc'),
                    subtitle: Text(
                      hasRange ? _formatDate(tempEnd) : 'Cùng ngày (1 ngày)',
                    ),
                    trailing: hasRange
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            tooltip: 'Về 1 ngày',
                            onPressed: () => setDialogState(() {
                              tempEnd = tempStart;
                            }),
                          )
                        : null,
                    onTap: () async {
                      final picked = await _showSingleDatePicker(
                        initialDate: tempEnd,
                        firstDate: tempStart,
                        helpText: 'Chọn ngày kết thúc',
                      );
                      if (picked == null) return;
                      setDialogState(() {
                        tempEnd = DateTime(
                          picked.year,
                          picked.month,
                          picked.day,
                        );
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Huỷ'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Xong'),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted || confirmed != true) return;
    setState(() {
      _startDate = tempStart;
      _endDate = tempEnd;
      _validationError = null;
    });
  }

  Future<void> _openTimeRangeDialog() async {
    var tempStart = _startTime;
    var tempEnd = _endTime;
    String? dialogError;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Chọn thời gian'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.schedule_rounded, size: 20),
                    title: const Text('Giờ bắt đầu'),
                    subtitle: Text(
                      tempStart != null ? _formatTime(tempStart!) : 'Chưa đặt',
                    ),
                    trailing: tempStart != null
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () => setDialogState(() {
                              tempStart = null;
                              dialogError = null;
                            }),
                          )
                        : null,
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime:
                            tempStart ?? const TimeOfDay(hour: 9, minute: 0),
                        helpText: 'Chọn giờ bắt đầu',
                        cancelText: 'Huỷ',
                      );
                      if (picked == null) return;
                      setDialogState(() {
                        tempStart = picked;
                        dialogError = null;
                      });
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.more_time_rounded, size: 20),
                    title: const Text('Giờ kết thúc'),
                    subtitle: Text(
                      tempEnd != null ? _formatTime(tempEnd!) : 'Tùy chọn',
                    ),
                    trailing: tempEnd != null
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () => setDialogState(() {
                              tempEnd = null;
                              dialogError = null;
                            }),
                          )
                        : null,
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime:
                            tempEnd ??
                            tempStart ??
                            const TimeOfDay(hour: 10, minute: 0),
                        helpText: 'Chọn giờ kết thúc',
                        cancelText: 'Huỷ',
                      );
                      if (picked == null) return;
                      setDialogState(() {
                        tempEnd = picked;
                        dialogError = null;
                      });
                    },
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      dialogError!,
                      style: TextStyle(
                        color: context.semanticColors.danger,
                        fontSize: AppTypography.bodySmall,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Huỷ'),
                ),
                FilledButton(
                  onPressed: () {
                    // Chỉ ràng buộc giờ kết thúc >= giờ bắt đầu khi công việc diễn ra trong cùng 1 ngày
                    if (_startDate == _endDate &&
                        tempStart != null &&
                        tempEnd != null) {
                      final s = tempStart!.hour * 60 + tempStart!.minute;
                      final e = tempEnd!.hour * 60 + tempEnd!.minute;
                      if (e < s) {
                        setDialogState(() {
                          dialogError =
                              'Giờ kết thúc phải sau hoặc bằng giờ bắt đầu.';
                        });
                        return;
                      }
                    }
                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Xong'),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted || confirmed != true) return;
    setState(() {
      _startTime = tempStart;
      _endTime = tempEnd;
      _validationError = null;
    });
  }

  void _submit() {
    // Chỉ ràng buộc giờ kết thúc >= giờ bắt đầu khi công việc diễn ra trong cùng 1 ngày
    if (_startDate == _endDate && _startTime != null && _endTime != null) {
      final startMins = _startTime!.hour * 60 + _startTime!.minute;
      final endMins = _endTime!.hour * 60 + _endTime!.minute;
      if (endMins < startMins) {
        setState(() {
          _validationError = 'Giờ kết thúc phải sau hoặc bằng giờ bắt đầu.';
        });
        return;
      }
    }

    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() {
        _validationError = 'Vui lòng nhập tiêu đề công việc.';
      });
      return;
    }

    Navigator.pop(
      context,
      TodoEditorResult(
        title: title,
        description: _descCtrl.text.trim(),
        startDate: _startDate,
        endDate: _endDate,
        startTime: _startTime != null ? _formatTime(_startTime!) : null,
        endTime: _endTime != null ? _formatTime(_endTime!) : null,
        noteId: _selectedNoteId,
        reminderMinutes: List.unmodifiable(_reminderMinutes),
      ),
    );
  }

  String _reminderChipLabel() {
    if (_reminderMinutes.isEmpty) return 'Nhắc nhở';
    if (_reminderMinutes.length == 1) {
      return TodoNotificationService.formatOffsetLabel(_reminderMinutes.first);
    }
    return '${_reminderMinutes.length} nhắc nhở';
  }

  Future<void> _openReminderPickerDialog() async {
    final selected = Set<int>.of(_reminderMinutes);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Nhắc nhở'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final preset in TodoNotificationService.presets)
                      CheckboxListTile(
                        value: selected.contains(preset.minutes),
                        contentPadding: EdgeInsets.zero,
                        title: Text(preset.label),
                        onChanged: (checked) {
                          setDialogState(() {
                            if (checked == true) {
                              selected.add(preset.minutes);
                            } else {
                              selected.remove(preset.minutes);
                            }
                          });
                        },
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Huỷ'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Xong'),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted || confirmed != true) return;
    setState(() {
      _reminderMinutes = selected.toList()..sort();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialTodo != null;
    final primary = context.colorScheme.primary;
    final semantic = context.semanticColors;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: AppInsets.sheet,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isEditing ? 'Chỉnh sửa công việc' : 'Thêm công việc',
                    style: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _titleCtrl,
              onChanged: (_) {
                if (_validationError != null) {
                  setState(() => _validationError = null);
                }
              },
              decoration: const InputDecoration(
                labelText: 'Tiêu đề *',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Mô tả (tùy chọn)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Đúng 2 chip gọn trên 1 hàng: Ngày & Giờ
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _ScheduleChip(
                  icon: Icons.calendar_today_rounded,
                  label: _dateChipLabel(),
                  isActive: true,
                  onTap: _openDateRangeDialog,
                  onClear: _hasEndDate
                      ? () => setState(() {
                          _endDate = _startDate;
                          _validationError = null;
                        })
                      : null,
                ),
                _ScheduleChip(
                  icon: Icons.schedule_rounded,
                  label: _timeChipLabel(),
                  isActive: _hasTime,
                  onTap: _openTimeRangeDialog,
                  onClear: _hasTime
                      ? () => setState(() {
                          _startTime = null;
                          _endTime = null;
                          _validationError = null;
                        })
                      : null,
                ),
                if (widget.lockedNoteTitle != null)
                  _ScheduleChip(
                    icon: Icons.description,
                    label: _noteChipLabel(),
                    isActive: true,
                    onTap: null,
                  )
                else if (widget.availableNotes != null)
                  _ScheduleChip(
                    icon: Icons.description,
                    label: _noteChipLabel(),
                    isActive: _selectedNoteId != null,
                    onTap: _openNotePickerDialog,
                    onClear: _selectedNoteId != null
                        ? () => setState(() => _selectedNoteId = null)
                        : null,
                  ),
                _ScheduleChip(
                  icon: _reminderMinutes.isNotEmpty
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_rounded,
                  label: _reminderChipLabel(),
                  isActive: _reminderMinutes.isNotEmpty,
                  onTap: _openReminderPickerDialog,
                  onClear: _reminderMinutes.isNotEmpty
                      ? () => setState(() => _reminderMinutes.clear())
                      : null,
                ),
              ],
            ),
            if (_validationError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _validationError!,
                style: TextStyle(
                  color: semantic.danger,
                  fontSize: AppTypography.bodySmall,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Huỷ'),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: context.colorScheme.onPrimary,
                  ),
                  child: Text(isEditing ? 'Lưu' : 'Thêm'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  const _ScheduleChip({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final primary = context.colorScheme.primary;
    final semantic = context.semanticColors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 220),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          onClear != null ? AppSpacing.xs : AppSpacing.md,
          AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isActive ? primary.withAlpha(20) : semantic.subtleSurface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: isActive ? primary.withAlpha(110) : semantic.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isActive ? primary : semantic.textSecondary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppTypography.bodySmall,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                  color: isActive ? primary : semantic.textSecondary,
                ),
              ),
            ),
            if (onClear != null) ...[
              const SizedBox(width: 2),
              InkWell(
                onTap: onClear,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(Icons.close_rounded, size: 15, color: primary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Tách riêng việc lắng nghe bàn phím để chỉ cập nhật padding mà không rebuild toàn bộ form bên trong.
class _KeyboardInsetPadding extends StatelessWidget {
  final Widget child;

  const _KeyboardInsetPadding({required this.child});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: child,
    );
  }
}

// Ép showDatePicker hiển thị và parse ngày nhập tay theo chuẩn dd/MM/yyyy
class _DdMmYyyyCalendarDelegate extends GregorianCalendarDelegate {
  const _DdMmYyyyCalendarDelegate();

  static final DateFormat _format = DateFormat('dd/MM/yyyy');

  @override
  String formatCompactDate(DateTime date, MaterialLocalizations localizations) {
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
