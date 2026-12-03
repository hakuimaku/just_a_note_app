import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/todo/todo_edit_dialog.dart';
import 'package:table_calendar/table_calendar.dart';

class TodoScreen extends StatelessWidget {
  final TodoViewModel viewModel;

  const TodoScreen({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final holidays = viewModel.getHolidaysForDay(viewModel.selectedDay);
        final holidayError = viewModel.holidayError;
        final todos = viewModel.todosForSelectedDay;
        final dateLabel = DateFormat('EEEE, dd/MM/yyyy', 'vi_VN')
            .format(viewModel.selectedDay);

        return CustomScrollView(
          slivers: [
            // ── 1. LỊCH ──
            SliverToBoxAdapter(child: _buildCalendar(context)),

            // ── 2. NGÀY ĐANG CHỌN + NÚT THÊM ──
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

            // ── 3. LỖI TẢI NGÀY LỄ (nếu có) ──
            if (holidayError != null)
              SliverToBoxAdapter(
                child: _buildHolidayErrorBanner(context, holidayError),
              ),

            // ── 4. NGÀY LỄ (nếu có) ──
            if (holidays.isNotEmpty)
              SliverToBoxAdapter(child: _buildHolidayBanner(holidays)),

            // ── 5. DANH SÁCH TODOS ──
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
      },
    );
  }
  // ── Đánh dấu trên lịch ──
  Widget _buildCalendar(BuildContext context) {
    return TableCalendar(
      locale: 'vi_VN',
      firstDay: DateTime(2020),
      lastDay: DateTime(2100),
      focusedDay: viewModel.focusedMonth,
      selectedDayPredicate: (day) =>
          isSameDay(day, viewModel.selectedDay),
      onDaySelected: (selected, focused) {
        viewModel.selectDay(selected);
      },
      onPageChanged: (focusedDay) {
        viewModel.onPageChanged(focusedDay);
      },
      calendarFormat: CalendarFormat.month,
      headerStyle: HeaderStyle(
        formatButtonVisible: false,
        titleCentered: true,
        titleTextStyle: const TextStyle(
          fontSize: AppTypography.titleMedium,
          fontWeight: FontWeight.bold,
        ),
      ),
      calendarStyle: CalendarStyle(
        selectedDecoration: BoxDecoration(
          color: context.colorScheme.primary,
          shape: BoxShape.circle,
        ),
        todayDecoration: BoxDecoration(
          color: context.colorScheme.primary.withAlpha(80),
          shape: BoxShape.circle,
        ),
        markerDecoration: const BoxDecoration(
          color: Colors.orange,
          shape: BoxShape.circle,
        ),
        holidayTextStyle:
        const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
      ),
      // Vẽ marker: chấm cam = có todos, chữ đỏ = ngày lễ
      calendarBuilders: CalendarBuilders(
        markerBuilder: (context, day, _) {
          final hasTodo = viewModel.hasTodoOnDate(day);
          final hasHoliday = viewModel.hasHolidayOnDate(day);
          if (!hasTodo && !hasHoliday) return null;
          return Positioned(
            bottom: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasHoliday)
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                if (hasTodo)
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: const BoxDecoration(
                      color: Colors.orange,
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

  Widget _buildHolidayBanner(List<String> holidays) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        border: Border.all(color: Colors.red.shade200),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.celebration, color: Colors.red, size: 16),
              const SizedBox(width: 6),
              Text(
                'Ngày lễ',
                style: TextStyle(
                  color: Colors.red.shade700,
                  fontWeight: FontWeight.bold,
                  fontSize: AppTypography.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ...holidays.map((name) => Text(
            '• $name',
            style: TextStyle(
              color: Colors.red.shade800,
              fontSize: AppTypography.bodySmall,
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildTodoCard(BuildContext context, Todo todo) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: context.semanticColors.border),
      ),
      elevation: 0,
      child: ListTile(
        leading: Checkbox(
          value: todo.isDone,
          activeColor: context.colorScheme.primary,
          onChanged: (_) => viewModel.toggleDone(todo),
        ),
        title: Text(
          todo.title,
          style: TextStyle(
            decoration:
            todo.isDone ? TextDecoration.lineThrough : null,
            color: todo.isDone
                ? context.semanticColors.textMuted
                : AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: todo.description.isNotEmpty
            ? Text(
          todo.description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: context.semanticColors.textSecondary),
        )
            : null,
        trailing: PopupMenuButton<String>(
          onSelected: (val) async {
            if (val == 'edit') {
              final result = await TodoEditorDialog.show(
                context,
                initialDate: todo.dueDate,
                initialTodo: todo,
              );
              if (result == null) return;
              await viewModel.updateTodo(
                todo,
                title: result['title'] as String,
                description: result['description'] as String,
                dueDate: result['dueDate'] as DateTime,
              );
            } else if (val == 'delete') {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Xoá công việc'),
                  content: Text('Xoá "${todo.title}"?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Huỷ'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text(
                        'Xoá',
                        style: TextStyle(color: AppColors.danger),
                      ),
                    ),
                  ],
                ),
              );
              if (confirmed == true) await viewModel.deleteTodo(todo);
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
            const PopupMenuItem(
                value: 'delete',
                child: Text('Xoá', style: TextStyle(color: AppColors.danger))),
          ],
        ),
        onTap: () => viewModel.toggleDone(todo),
      ),
    );
  }

  // ── ACTION: MỞ DIALOG THÊM TODOS ──

  Future<void> _addTodo(BuildContext context) async {
    final result = await TodoEditorDialog.show(
      context,
      initialDate: viewModel.selectedDay,
    );
    if (result == null) return;
    await viewModel.addTodo(
      title: result['title'] as String,
      description: result['description'] as String,
      dueDate: result['dueDate'] as DateTime,
    );
  }
}