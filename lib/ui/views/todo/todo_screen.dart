import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/core/vietnamese_search.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/ui/app_search_bar.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/note_editor_screen.dart';
import 'package:just_a_note_app/ui/views/todo/todo_actions.dart';
import 'package:just_a_note_app/ui/views/todo/todo_card.dart';
import 'package:just_a_note_app/ui/views/todo/todo_edit_dialog.dart';
import 'package:just_a_note_app/ui/views/todo/todo_overview_tab.dart';
import 'package:table_calendar/table_calendar.dart';

class TodoScreen extends StatefulWidget {
  final TodoViewModel viewModel;
  final NoteViewModel? noteViewModel;
  final TagViewModel? tagViewModel;
  final SettingsViewModel? settingsViewModel;
  final String searchQuery;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onClearSearch;

  const TodoScreen({
    super.key,
    required this.viewModel,
    this.noteViewModel,
    this.tagViewModel,
    this.settingsViewModel,
    this.searchQuery = '',
    this.onSearchChanged,
    this.onClearSearch,
  });

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
  int _selectedTab = 0;
  int _lastHandledFocusSeq = 0;
  Timer? _highlightTimer;
  final ScrollController _calendarScrollController = ScrollController();
  final Map<String, GlobalKey> _todoItemKeys = {};

  TodoViewModel get viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_syncFocusRequest);
    _syncFocusRequest();
  }

  @override
  void didUpdateWidget(covariant TodoScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_syncFocusRequest);
      widget.viewModel.addListener(_syncFocusRequest);
      _syncFocusRequest();
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_syncFocusRequest);
    _highlightTimer?.cancel();
    _calendarScrollController.dispose();
    super.dispose();
  }

  void _syncFocusRequest() {
    final focusedId = viewModel.focusedTodoId;
    final seq = viewModel.focusRequestSeq;
    if (focusedId == null || seq == _lastHandledFocusSeq) return;

    if (_selectedTab != 0 && mounted) {
      setState(() => _selectedTab = 0);
    }

    final index =
        viewModel.todosForSelectedDay.indexWhere((t) => t.id == focusedId);
    if (index == -1) return;

    _lastHandledFocusSeq = seq;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToFocusedTodo(focusedId, index);
    });
    _highlightTimer?.cancel();
    _highlightTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) viewModel.clearFocusedTodo();
    });
  }

  void _scrollToFocusedTodo(String todoId, int index) {
    if (!mounted) return;
    final targetContext = _todoItemKeys[todoId]?.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        alignment: 0.3,
      );
      return;
    }
    if (!_calendarScrollController.hasClients) return;
    final estimatedOffset = (360.0 + index * 84.0).clamp(
      0.0,
      _calendarScrollController.position.maxScrollExtent,
    );
    _calendarScrollController.jumpTo(estimatedOffset);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final retryContext = _todoItemKeys[todoId]?.currentContext;
      if (retryContext != null) {
        Scrollable.ensureVisible(
          retryContext,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          alignment: 0.3,
        );
      }
    });
  }

  Future<void> _openLinkedNote(Note note) async {
    final noteVm = widget.noteViewModel;
    final tagVm = widget.tagViewModel;
    final settingsVm = widget.settingsViewModel;
    if (noteVm == null || tagVm == null || settingsVm == null) return;

    final current = await noteVm.noteForEditor(note.id);
    if (!mounted ||
        current == null ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          viewModel: noteVm,
          tagViewModel: tagVm,
          settingsViewModel: settingsVm,
          todoViewModel: viewModel,
          note: current,
          onOpenTodoScreen: (targetTodo) {
            if (targetTodo != null) {
              viewModel.focusTodo(targetTodo);
            }
          },
        ),
      ),
    );
  }

  Future<void> _editTodo(Todo todo) async {
    final result = await TodoEditorDialog.show(
      context,
      initialDate: todo.dueDate,
      initialTodo: todo,
      availableNotes: widget.noteViewModel?.notes,
    );
    if (!mounted || result == null) return;
    await viewModel.updateTodo(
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

  Future<void> _deleteTodo(Todo todo) async {
    final confirmed = await confirmDeleteTodo(context, todo);
    if (!mounted || !confirmed) return;
    await viewModel.deleteTodo(todo);
  }

  void _focusTodoFromOverview(Todo todo) {
    setState(() => _selectedTab = 0);
    viewModel.focusTodo(todo);
  }

  @override
  Widget build(BuildContext context) {
    final listenable = widget.noteViewModel != null
        ? Listenable.merge([viewModel, widget.noteViewModel!])
        : viewModel;

    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final overdueCount = viewModel.overview.overdueCount;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xs,
                AppSpacing.xl,
                AppSpacing.sm,
              ),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: context.colorScheme.primary,
                    selectedForegroundColor: context.colorScheme.onPrimary,
                    backgroundColor: context.colorScheme.surface,
                    foregroundColor: context.semanticColors.textSecondary,
                    side: BorderSide(color: context.semanticColors.border),
                  ),
                  segments: [
                    const ButtonSegment<int>(
                      value: 0,
                      label: Text('Lịch'),
                      icon: Icon(Icons.calendar_month_rounded, size: 18),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      label: Text(
                        overdueCount > 0
                            ? 'Tổng quan ($overdueCount)'
                            : 'Tổng quan',
                      ),
                      icon: const Icon(Icons.insights_rounded, size: 18),
                    ),
                  ],
                  selected: {_selectedTab},
                  onSelectionChanged: (selection) {
                    setState(() => _selectedTab = selection.first);
                  },
                ),
              ),
            ),
            Expanded(
              child: PullToSearchContainer(
                enabled: widget.onSearchChanged != null,
                query: widget.searchQuery,
                hintText: 'Tìm kiếm công việc',
                onChanged: widget.onSearchChanged,
                onClear: widget.onClearSearch,
                child: widget.searchQuery.trim().isNotEmpty
                    ? _buildSearchResults(context)
                    : (_selectedTab == 0
                          ? _buildCalendarTab(context)
                          : TodoOverviewTab(
                              viewModel: viewModel,
                              onFocusTodo: _focusTodoFromOverview,
                            )),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchResults(BuildContext context) {
    final searchMatches = viewModel.allTodos
        .where((t) => matchesVietnameseQuery(t.title, widget.searchQuery))
        .toList();

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        if (searchMatches.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: AppInsets.page,
                child: Text(
                  'Không tìm thấy công việc nào cho "${widget.searchQuery.trim()}"',
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.semanticColors.textSecondary,
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.sm,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            sliver: SliverList.builder(
              itemCount: searchMatches.length,
              itemBuilder: (context, index) => _buildTodoCard(
                context,
                searchMatches[index],
                showSingleDayDate: true,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCalendarTab(BuildContext context) {
    final holidays = viewModel.getHolidaysForDay(viewModel.selectedDay);
    final holidayError = viewModel.holidayError;
    final todos = viewModel.todosForSelectedDay;
    final dateLabel = DateFormat('EEEE, dd/MM/yyyy', 'vi_VN')
        .format(viewModel.selectedDay);
    final now = DateTime.now();
    final isViewingToday =
        isSameDay(viewModel.selectedDay, now) &&
        viewModel.focusedMonth.year == now.year &&
        viewModel.focusedMonth.month == now.month;

    return CustomScrollView(
      controller: _calendarScrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
          SliverToBoxAdapter(child: _buildCalendar(context)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.md,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      dateLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: AppTypography.titleMedium,
                      ),
                    ),
                  ),
                  if (!isViewingToday) ...[
                    OutlinedButton.icon(
                      onPressed: () => viewModel.selectDay(DateTime.now()),
                      icon: const Icon(Icons.today_rounded, size: AppIconSize.sm),
                      label: const Text('Hôm nay'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.colorScheme.primary,
                        side: BorderSide(color: context.semanticColors.border),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  IconButton.filled(
                    icon: const Icon(Icons.add),
                    style: IconButton.styleFrom(
                      backgroundColor: context.colorScheme.primary,
                      foregroundColor: context.colorScheme.onPrimary,
                    ),
                    onPressed: () => _addTodo(context),
                    tooltip: 'Thêm công việc',
                  ),
                ],
              ),
            ),
          ),
          if (holidayError != null)
            SliverToBoxAdapter(
              child: _buildHolidayErrorBanner(context, holidayError),
            ),
          if (holidays.isNotEmpty)
            SliverToBoxAdapter(child: _buildHolidayBanner(context, holidays)),
          if (todos.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Center(
                  child: Text(
                    'Chưa có công việc nào trong ngày này.\nBấm + để thêm mới.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.semanticColors.textMuted),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                88,
              ),
              sliver: SliverList.builder(
                itemCount: todos.length,
                itemBuilder: (context, index) =>
                    _buildTodoCard(context, todos[index]),
              ),
            ),
      ],
    );
  }

  Widget _buildCalendar(BuildContext context) {
    final primary = context.colorScheme.primary;
    final semantic = context.semanticColors;
    return TableCalendar(
      locale: 'vi_VN',
      firstDay: DateTime(2020),
      lastDay: DateTime(2100),
      focusedDay: viewModel.focusedMonth,
      selectedDayPredicate: (day) => isSameDay(day, viewModel.selectedDay),
      onDaySelected: (selected, focused) {
        viewModel.selectDay(selected);
      },
      onPageChanged: (focusedDay) {
        viewModel.onPageChanged(focusedDay);
      },
      onHeaderTapped: (_) => _pickMonthYear(context),
      calendarFormat: CalendarFormat.month,
      // Chừa khoảng trống đáy ô lịch cho hàng chấm marker không đè lên số ngày
      rowHeight: 56,
      headerStyle: const HeaderStyle(
        formatButtonVisible: false,
        titleCentered: true,
        titleTextStyle: TextStyle(
          fontSize: AppTypography.titleMedium,
          fontWeight: FontWeight.bold,
        ),
      ),
      calendarStyle: CalendarStyle(
        cellMargin: const EdgeInsets.fromLTRB(6, 4, 6, 12),
        selectedDecoration: BoxDecoration(
          color: primary,
          shape: BoxShape.circle,
        ),
        todayDecoration: BoxDecoration(
          color: primary.withAlpha(80),
          shape: BoxShape.circle,
        ),
        markerDecoration: BoxDecoration(
          color: primary,
          shape: BoxShape.circle,
        ),
        holidayTextStyle: TextStyle(
          color: semantic.holiday,
          fontWeight: FontWeight.bold,
        ),
      ),
      // Chấm màu holiday = ngày lễ; chấm màu danger = có công việc quá hạn; chấm màu primary = có công việc
      calendarBuilders: CalendarBuilders(
        headerTitleBuilder: (context, day) {
          final label = 'Tháng ${day.month} năm ${day.year}';
          return Center(
            child: InkWell(
              onTap: () => _pickMonthYear(context),
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: AppTypography.titleMedium,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: AppIconSize.md,
                      color: semantic.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        markerBuilder: (context, day, _) {
          final hasTodo = viewModel.hasTodoOnDate(day);
          final hasOverdue = viewModel.hasOverdueTodoOnDate(day);
          final hasHoliday = viewModel.hasHolidayOnDate(day);
          if (!hasTodo && !hasHoliday) return null;
          return Positioned(
            bottom: 3,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasHoliday)
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: semantic.holiday,
                      shape: BoxShape.circle,
                    ),
                  ),
                if (hasTodo)
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: hasOverdue ? semantic.danger : primary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHolidayErrorBanner(BuildContext context, String error) {
    final semantic = context.semanticColors;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        0,
      ),
      padding: AppInsets.banner,
      decoration: BoxDecoration(
        color: semantic.subtleSurface,
        border: Border.all(color: semantic.danger.withAlpha(80)),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(
            Icons.wifi_off_rounded,
            color: semantic.danger,
            size: AppIconSize.sm,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              error,
              style: TextStyle(
                color: semantic.danger,
                fontSize: AppTypography.bodySmall,
              ),
            ),
          ),
          TextButton(
            onPressed: viewModel.isLoadingHolidays
                ? null
                : viewModel.retryFetchHolidays,
            child: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  Widget _buildHolidayBanner(BuildContext context, List<String> holidays) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        0,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: context.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.celebration,
                color: semantic.holiday,
                size: AppIconSize.sm,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Ngày lễ',
                style: textTheme.bodySmall?.copyWith(
                  color: semantic.holiday,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ...holidays.map(
            (name) => Text(
              '• $name',
              style: textTheme.bodyMedium?.copyWith(
                fontSize: AppTypography.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodoCard(
    BuildContext context,
    Todo todo, {
    bool showSingleDayDate = false,
  }) {
    final linkedNote = todo.noteId != null
        ? widget.noteViewModel?.getNoteById(todo.noteId!)
        : null;
    final itemKey = _todoItemKeys.putIfAbsent(todo.id, GlobalKey.new);
    return KeyedSubtree(
      key: itemKey,
      child: TodoCard(
        todo: todo,
        showSingleDayDate: showSingleDayDate,
        linkedNoteTitle:
            linkedNote != null ? noteDisplayTitle(linkedNote) : null,
        onTapLinkedNote:
            linkedNote != null ? () => _openLinkedNote(linkedNote) : null,
        isHighlighted: viewModel.focusedTodoId == todo.id,
        onToggleDone: () => toggleTodoWithFeedback(context, viewModel, todo),
        onEdit: () => _editTodo(todo),
        onDelete: () => _deleteTodo(todo),
      ),
    );
  }

  Future<void> _pickMonthYear(BuildContext context) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => _MonthYearPickerDialog(
        initialDate: viewModel.focusedMonth,
      ),
    );
    if (!mounted || picked == null) return;
    await viewModel.onPageChanged(picked);
  }

  Future<void> _addTodo(BuildContext context) async {
    final result = await TodoEditorDialog.show(
      context,
      initialDate: viewModel.selectedDay,
      availableNotes: widget.noteViewModel?.notes,
    );
    if (result == null) return;
    await viewModel.addTodo(
      title: result.title,
      description: result.description,
      dueDate: result.startDate,
      endDate: result.endDate,
      startTime: result.startTime,
      endTime: result.endTime,
      noteId: result.noteId,
      reminderMinutes: result.reminderMinutes,
    );
  }
}

// Hộp thoại chọn nhanh tháng/năm cho lịch To-do (phạm vi khớp firstDay..lastDay của TableCalendar)
class _MonthYearPickerDialog extends StatefulWidget {
  final DateTime initialDate;

  const _MonthYearPickerDialog({required this.initialDate});

  @override
  State<_MonthYearPickerDialog> createState() => _MonthYearPickerDialogState();
}

class _MonthYearPickerDialogState extends State<_MonthYearPickerDialog> {
  static const int _firstYear = 2020;
  static const int _lastYear = 2100;

  late int _displayYear;
  bool _pickingYear = false;

  @override
  void initState() {
    super.initState();
    _displayYear = widget.initialDate.year.clamp(_firstYear, _lastYear);
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.colorScheme.primary;
    final onPrimary = context.colorScheme.onPrimary;
    final semantic = context.semanticColors;
    final now = DateTime.now();

    return AlertDialog(
      scrollable: true,
      titlePadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: !_pickingYear && _displayYear > _firstYear
                ? () => setState(() => _displayYear--)
                : null,
            icon: const Icon(Icons.chevron_left_rounded),
            tooltip: 'Năm trước',
          ),
          InkWell(
            onTap: () => setState(() => _pickingYear = !_pickingYear),
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Năm $_displayYear',
                    style: const TextStyle(
                      fontSize: AppTypography.titleMedium,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    _pickingYear
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: AppIconSize.md,
                    color: semantic.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: !_pickingYear && _displayYear < _lastYear
                ? () => setState(() => _displayYear++)
                : null,
            icon: const Icon(Icons.chevron_right_rounded),
            tooltip: 'Năm sau',
          ),
        ],
      ),
      content: SizedBox(
        width: 280,
        child: _pickingYear
            ? SizedBox(
                height: 220,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var rowStart = _firstYear;
                          rowStart <= _lastYear;
                          rowStart += 3) ...[
                        if (rowStart > _firstYear)
                          const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            for (var offset = 0; offset < 3; offset++) ...[
                              if (offset > 0)
                                const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: rowStart + offset <= _lastYear
                                    ? _buildYearCell(
                                        year: rowStart + offset,
                                        primary: primary,
                                        onPrimary: onPrimary,
                                        semantic: semantic,
                                        currentYear: now.year,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var row = 0; row < 4; row++) ...[
                    if (row > 0) const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        for (var col = 0; col < 3; col++) ...[
                          if (col > 0) const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _buildMonthCell(
                              context,
                              month: row * 3 + col + 1,
                              primary: primary,
                              onPrimary: onPrimary,
                              semantic: semantic,
                              now: now,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Huỷ'),
        ),
      ],
    );
  }

  Widget _buildYearCell({
    required int year,
    required Color primary,
    required Color onPrimary,
    required AppSemanticColors semantic,
    required int currentYear,
  }) {
    final isSelected = year == _displayYear;
    final isCurrentYear = year == currentYear;
    return InkWell(
      onTap: () => setState(() {
        _displayYear = year;
        _pickingYear = false;
      }),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? primary : semantic.subtleSurface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: !isSelected && isCurrentYear
              ? Border.all(color: primary)
              : null,
        ),
        child: Text(
          '$year',
          style: TextStyle(
            color: isSelected ? onPrimary : AppColors.textPrimary,
            fontWeight: isSelected || isCurrentYear
                ? FontWeight.w600
                : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildMonthCell(
    BuildContext context, {
    required int month,
    required Color primary,
    required Color onPrimary,
    required AppSemanticColors semantic,
    required DateTime now,
  }) {
    final isSelected =
        _displayYear == widget.initialDate.year &&
        month == widget.initialDate.month;
    final isCurrentMonth = _displayYear == now.year && month == now.month;
    return InkWell(
      onTap: () => Navigator.pop(context, DateTime(_displayYear, month, 1)),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? primary : semantic.subtleSurface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: !isSelected && isCurrentMonth
              ? Border.all(color: primary)
              : null,
        ),
        child: Text(
          'Thg $month',
          style: TextStyle(
            color: isSelected ? onPrimary : AppColors.textPrimary,
            fontWeight: isSelected || isCurrentMonth
                ? FontWeight.w600
                : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
