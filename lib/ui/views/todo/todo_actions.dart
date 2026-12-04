import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/models/todo_gamification.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';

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
          child: const Text(
            'Xoá',
            style: TextStyle(color: AppColors.danger),
          ),
        ),
      ],
    ),
  );
  return confirmed == true;
}
