import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/models/todo_gamification.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:intl/intl.dart';
import 'package:just_a_note_app/services/todo_notification_service.dart';

String noteDisplayTitle(Note note) {
  final title = note.title.trim();
  if (title.isNotEmpty) return title;
  final firstLine = note.content
      .split('\n')
      .map((line) => line.trim())
      .firstWhere((line) => line.isNotEmpty, orElse: () => '');
  return firstLine.isNotEmpty ? firstLine : 'Ghi chú không tiêu đề';
}

Future<void> toggleTodoWithFeedback(
  BuildContext context,
  TodoViewModel viewModel,
  Todo todo,
) async {
  final reward = await viewModel.toggleDone(todo);
  if (!context.mounted || reward == null || !reward.hasAnyReward) return;
  await showTodoRewardFeedback(context, viewModel, reward);
}

// Lên cấp hoặc mở khóa huy hiệu hiện dialog nổi bật; chỉ cộng XP thường thì hiện SnackBar ngắn gọn
Future<void> showTodoRewardFeedback(
  BuildContext context,
  TodoViewModel viewModel,
  CompletionReward reward,
) async {
  if (reward.leveledUp || reward.unlockedAchievements.isNotEmpty) {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final primary = dialogContext.colorScheme.primary;
        return AlertDialog(
          title: Row(
            children: [
              Icon(
                reward.leveledUp
                    ? Icons.workspace_premium_rounded
                    : Icons.emoji_events_rounded,
                color: primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  reward.leveledUp
                      ? 'Lên cấp ${reward.newLevel}!'
                      : 'Mở khóa huy hiệu!',
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (reward.xpGained > 0)
                Text(
                  '+${reward.xpGained} XP',
                  style: TextStyle(
                    color: primary,
                    fontWeight: FontWeight.bold,
                    fontSize: AppTypography.titleMedium,
                  ),
                ),
              if (reward.unlockedAchievements.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                ...reward.unlockedAchievements.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      children: [
                        Icon(a.icon, color: primary, size: 20),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                a.description,
                                style: TextStyle(
                                  fontSize: AppTypography.bodySmall,
                                  color: dialogContext.semanticColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tuyệt vời'),
            ),
          ],
        );
      },
    );
    return;
  }

  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(
          '+${reward.xpGained} XP • Cấp ${viewModel.progress.level} '
          '(Chuỗi ${viewModel.progress.currentStreak} ngày)',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
}

Future<bool> confirmDeleteTodo(BuildContext context, Todo todo) async {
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
          child: const Text('Xoá', style: TextStyle(color: AppColors.danger)),
        ),
      ],
    ),
  );
  return confirmed == true;
}

Future<void> showTodoDetailSheet(
  BuildContext context, {
  required Todo todo,
  String? linkedNoteTitle,
  VoidCallback? onTapLinkedNote,
  required VoidCallback onToggleDone,
  required VoidCallback onEdit,
  VoidCallback? onDelete,
}) {
  final dateText = todo.isMultiDay
      ? '${DateFormat('dd/MM/yyyy').format(todo.dueDate)} → ${DateFormat('dd/MM/yyyy').format(todo.endDate)}'
      : DateFormat('dd/MM/yyyy').format(todo.dueDate);

  final String timeText;
  if (todo.startTime != null && todo.endTime != null) {
    timeText = '${todo.startTime} - ${todo.endTime}';
  } else if (todo.startTime != null) {
    timeText = todo.startTime!;
  } else if (todo.endTime != null) {
    timeText = 'Đến ${todo.endTime}';
  } else {
    timeText = 'Cả ngày';
  }

  final hasReminders = !todo.isDone && todo.reminderMinutes.isNotEmpty;
  final remindersText = todo.reminderMinutes
      .map(TodoNotificationService.formatOffsetLabel)
      .join(', ');
  final noteTitle = linkedNoteTitle?.trim();
  final hasLinkedNote = noteTitle != null && noteTitle.isNotEmpty;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (sheetContext) {
      final semantic = sheetContext.semanticColors;
      final primary = sheetContext.colorScheme.primary;
      final isOverdue = todo.isOverdue();

      final statusLabel = todo.isDone
          ? 'Đã hoàn thành'
          : (isOverdue ? 'Quá hạn' : 'Đang làm');
      final statusColor = todo.isDone
          ? primary
          : (isOverdue ? semantic.danger : semantic.textSecondary);

      final buttonShape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      );
      const buttonPadding = EdgeInsets.symmetric(vertical: AppSpacing.md);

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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xxs,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withAlpha(24),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: AppTypography.caption,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (onDelete != null)
                    IconButton(
                      icon: Icon(Icons.delete_rounded, color: semantic.danger),
                      tooltip: 'Xoá công việc',
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        onDelete();
                      },
                    ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.pop(sheetContext),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                todo.title,
                style: sheetContext.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: todo.isDone ? semantic.textMuted : null,
                  decoration: todo.isDone ? TextDecoration.lineThrough : null,
                ),
              ),
              if (todo.description.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  todo.description.trim(),
                  style: sheetContext.textTheme.bodyMedium?.copyWith(
                    color: semantic.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: semantic.subtleSurface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: semantic.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _DetailMetaRow(
                      icon: Icons.date_range_rounded,
                      iconColor: semantic.textSecondary,
                      text: '$dateText  •  $timeText',
                    ),
                    if (hasReminders) ...[
                      const Divider(height: 1),
                      _DetailMetaRow(
                        icon: Icons.notifications_active_rounded,
                        iconColor: primary,
                        text: remindersText,
                      ),
                    ],
                    if (hasLinkedNote) ...[
                      const Divider(height: 1),
                      _DetailMetaRow(
                        icon: Icons.description_rounded,
                        iconColor: primary,
                        text: noteTitle,
                        textColor: onTapLinkedNote != null ? primary : null,
                        fontWeight: FontWeight.w500,
                        trailing: onTapLinkedNote != null
                            ? Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: primary,
                              )
                            : null,
                        onTap: onTapLinkedNote == null
                            ? null
                            : () {
                                Navigator.pop(sheetContext);
                                onTapLinkedNote();
                              },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: Icon(
                        todo.isDone
                            ? Icons.replay_rounded
                            : Icons.check_circle_rounded,
                      ),
                      label: Text(todo.isDone ? 'Mở lại' : 'Hoàn thành'),
                      style: OutlinedButton.styleFrom(
                        shape: buttonShape,
                        padding: buttonPadding,
                        side: BorderSide(color: semantic.border),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        onToggleDone();
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.edit_rounded),
                      label: const Text('Chỉnh sửa'),
                      style: FilledButton.styleFrom(
                        shape: buttonShape,
                        padding: buttonPadding,
                      ),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        onEdit();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _DetailMetaRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String text;
  final Color? textColor;
  final FontWeight? fontWeight;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _DetailMetaRow({
    required this.icon,
    required this.iconColor,
    required this.text,
    this.textColor,
    this.fontWeight,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: context.textTheme.bodyMedium?.copyWith(
                color: textColor,
                fontWeight: fontWeight,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.xs),
            trailing!,
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}
