import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/ui/views/todo/todo_actions.dart';

class TodoCard extends StatelessWidget {
  final Todo todo;
  final VoidCallback onToggleDone;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final String? linkedNoteTitle;
  final VoidCallback? onTapLinkedNote;
  final VoidCallback? onFocusInCalendar;
  final bool showSingleDayDate;
  final bool isHighlighted;

  const TodoCard({
    super.key,
    required this.todo,
    required this.onToggleDone,
    required this.onEdit,
    required this.onDelete,
    this.linkedNoteTitle,
    this.onTapLinkedNote,
    this.onFocusInCalendar,
    this.showSingleDayDate = false,
    this.isHighlighted = false,
  });

  (String?, String?) _buildScheduleParts() {
    final String? datePart;
    if (todo.isMultiDay) {
      datePart =
          '${DateFormat('dd/MM').format(todo.dueDate)} → ${DateFormat('dd/MM').format(todo.endDate)}';
    } else if (showSingleDayDate) {
      datePart = DateFormat('dd/MM/yyyy').format(todo.dueDate);
    } else {
      datePart = null;
    }

    final String? timePart;
    if (todo.startTime != null && todo.endTime != null) {
      timePart = '${todo.startTime} - ${todo.endTime}';
    } else if (todo.startTime != null) {
      timePart = todo.startTime;
    } else if (todo.endTime != null) {
      timePart = 'Đến ${todo.endTime}';
    } else {
      timePart = null;
    }
    return (datePart, timePart);
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final primary = context.colorScheme.primary;
    final (datePart, timePart) = _buildScheduleParts();
    final hasReminder = !todo.isDone && todo.reminderMinutes.isNotEmpty;
    final hasSchedule = datePart != null || timePart != null || hasReminder;
    final isOverdue = todo.isOverdue();
    final noteTitle = linkedNoteTitle?.trim();
    final hasLinkedNote = noteTitle != null && noteTitle.isNotEmpty;
    final hasSubtitle =
        todo.description.isNotEmpty ||
        hasSchedule ||
        isOverdue ||
        hasLinkedNote;

    final BorderSide cardBorderSide;
    if (isHighlighted) {
      cardBorderSide = BorderSide(color: primary, width: 2.0);
    } else if (isOverdue) {
      cardBorderSide = BorderSide(
        color: semantic.danger.withAlpha(140),
        width: 2.0,
      );
    } else {
      cardBorderSide = BorderSide.none;
    }

    return Card(
      key: ValueKey(todo.id),
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      color: isHighlighted
          ? Color.alphaBlend(primary.withAlpha(24), context.colorScheme.surface)
          : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: cardBorderSide,
      ),
      elevation: 0,
      child: ListTile(
        leading: Checkbox(
          value: todo.isDone,
          activeColor: primary,
          onChanged: (_) => onToggleDone(),
        ),
        title: Text(
          todo.title,
          style: TextStyle(
            decoration: todo.isDone ? TextDecoration.lineThrough : null,
            color: todo.isDone ? semantic.textMuted : AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: hasSubtitle
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (todo.description.isNotEmpty)
                    Text(
                      todo.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: semantic.textSecondary),
                    ),
                  if (hasSchedule || isOverdue)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xxs),
                      child: Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontSize: AppTypography.bodySmall,
                            color: semantic.textMuted,
                          ),
                          children: [
                            if (datePart != null) ...[
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 3),
                                  child: Icon(
                                    Icons.date_range_rounded,
                                    size: 13,
                                    color: semantic.textMuted,
                                  ),
                                ),
                              ),
                              TextSpan(text: datePart),
                              if (timePart != null || isOverdue)
                                const TextSpan(text: '  '),
                            ],
                            if (timePart != null) ...[
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 3),
                                  child: Icon(
                                    Icons.schedule_rounded,
                                    size: 13,
                                    color: semantic.textMuted,
                                  ),
                                ),
                              ),
                              TextSpan(text: timePart),
                              if (hasReminder || isOverdue)
                                const TextSpan(text: '  '),
                            ],
                            if (hasReminder) ...[
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 2),
                                  child: Icon(
                                    Icons.notifications_active_rounded,
                                    size: 13,
                                    color: primary,
                                  ),
                                ),
                              ),
                              TextSpan(
                                text: '${todo.reminderMinutes.length}',
                                style: TextStyle(
                                  color: primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (isOverdue) const TextSpan(text: '  '),
                            ],
                            if (isOverdue)
                              TextSpan(
                                text: 'Quá hạn',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: semantic.danger,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (hasLinkedNote)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: InkWell(
                        onTap: onTapLinkedNote,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: semantic.subtleSurface,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.description, size: 13, color: primary),
                              const SizedBox(width: AppSpacing.xs),
                              Flexible(
                                child: Text(
                                  noteTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: AppTypography.caption,
                                    color: primary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              )
            : null,
        trailing: PopupMenuButton<String>(
          onSelected: (val) {
            if (val == 'focus') {
              onFocusInCalendar?.call();
            } else if (val == 'edit') {
              onEdit();
            } else if (val == 'delete') {
              onDelete();
            }
          },
          itemBuilder: (_) => [
            if (onFocusInCalendar != null)
              const PopupMenuItem(value: 'focus', child: Text('Xem trên lịch')),
            const PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
            const PopupMenuItem(
              value: 'delete',
              child: Text('Xoá', style: TextStyle(color: AppColors.danger)),
            ),
          ],
        ),
        onTap: () => showTodoDetailSheet(
          context,
          todo: todo,
          linkedNoteTitle: linkedNoteTitle,
          onTapLinkedNote: onTapLinkedNote,
          onToggleDone: onToggleDone,
          onEdit: onEdit,
          onDelete: onDelete,
        ),
      ),
    );
  }
}
