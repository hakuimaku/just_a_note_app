import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/models/todo_gamification.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';

class TodoOverviewTab extends StatelessWidget {
  final TodoViewModel viewModel;
  final void Function(Todo todo) onFocusTodo;

  const TodoOverviewTab({
    super.key,
    required this.viewModel,
    required this.onFocusTodo,
  });

  void _showAchievementsDrawer(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) {
        return ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) {
            final progress = viewModel.progress;
            final unlockedCount = viewModel.unlockedAchievements.length;
            final totalAchievements = TodoAchievements.all.length;
            final primary = context.colorScheme.primary;
            final semantic = context.semanticColors;
            final textTheme = context.textTheme;

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              builder: (_, scrollController) {
                return ListView(
                  controller: scrollController,
                  padding: AppInsets.sheet,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Thành tích & Cấp độ',
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '$unlockedCount/$totalAchievements',
                          style: textTheme.titleSmall?.copyWith(
                            color: primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Tóm tắt Cấp độ, XP và Chuỗi ngày
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: semantic.subtleSurface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: primary,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                ),
                                child: Text(
                                  'Cấp ${progress.level}',
                                  style: TextStyle(
                                    color: context.colorScheme.onPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: AppTypography.bodySmall,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  '${progress.totalXp} XP',
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.local_fire_department_rounded,
                                size: 18,
                                color: progress.currentStreak > 0
                                    ? Colors.deepOrange
                                    : semantic.textMuted,
                              ),
                              const SizedBox(width: 2),
                              Flexible(
                                child: Text(
                                  '${progress.currentStreak} ngày (kỷ lục ${progress.bestStreak})',
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            child: LinearProgressIndicator(
                              value: progress.levelProgress,
                              minHeight: 7,
                              backgroundColor: context.colorScheme.surface,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${progress.xpInCurrentLevel} / ${progress.xpRequiredForNextLevel} XP lên cấp ${progress.level + 1}',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Danh sách huy hiệu
                    ...TodoAchievements.all.map((achievement) {
                      final isUnlocked =
                          viewModel.isAchievementUnlocked(achievement.id);
                      return Container(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: isUnlocked
                              ? context.colorScheme.surface
                              : semantic.subtleSurface,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: isUnlocked
                                ? primary.withAlpha(110)
                                : semantic.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: isUnlocked
                                    ? primary.withAlpha(28)
                                    : semantic.border.withAlpha(110),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                achievement.icon,
                                color: isUnlocked ? primary : semantic.textMuted,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    achievement.title,
                                    style: textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: isUnlocked
                                          ? null
                                          : semantic.textMuted,
                                    ),
                                  ),
                                  Text(
                                    achievement.description,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: semantic.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '+${achievement.xpBonus} XP',
                                  style: TextStyle(
                                    fontSize: AppTypography.caption,
                                    fontWeight: FontWeight.w700,
                                    color: isUnlocked
                                        ? primary
                                        : semantic.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Icon(
                                  isUnlocked
                                      ? Icons.check_circle_rounded
                                      : Icons.lock_rounded,
                                  size: 16,
                                  color: isUnlocked
                                      ? primary
                                      : semantic.textMuted,
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  String? _formatTodoSubtitle(Todo todo) {
    final parts = <String>[];
    if (todo.isMultiDay) {
      parts.add('Đến ${DateFormat('dd/MM').format(todo.endDate)}');
    }
    if (todo.startTime != null && todo.endTime != null) {
      parts.add('${todo.startTime} - ${todo.endTime}');
    } else if (todo.startTime != null) {
      parts.add(todo.startTime!);
    } else if (todo.endTime != null) {
      parts.add('Đến ${todo.endTime}');
    }
    if (parts.isNotEmpty) return parts.join(' • ');
    if (todo.description.isNotEmpty) return todo.description;
    return null;
  }

  // Phân nhóm công việc sắp tới theo mốc thời gian gần nhất để dễ quét theo mức độ ưu tiên
  Map<String, List<Todo>> _groupUpcomingByTime(
    List<Todo> upcoming,
    DateTime todayDate,
  ) {
    final groups = <String, List<Todo>>{};
    for (final todo in upcoming) {
      final startDate = DateTime(
        todo.dueDate.year,
        todo.dueDate.month,
        todo.dueDate.day,
      );
      final diffDays = startDate.difference(todayDate).inDays;
      final String label;
      if (diffDays <= 1) {
        label = 'Ngày mai';
      } else if (diffDays <= 7) {
        label = '7 ngày tới';
      } else if (startDate.year == todayDate.year &&
          startDate.month == todayDate.month) {
        label = 'Tháng này';
      } else {
        label = 'Tháng ${startDate.month}/${startDate.year}';
      }
      groups.putIfAbsent(label, () => []).add(todo);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final overview = viewModel.overview;
    final progress = viewModel.progress;
    final unlockedCount = viewModel.unlockedAchievements.length;
    final totalAchievements = TodoAchievements.all.length;
    final primary = context.colorScheme.primary;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final todayStr = Todo.formatDateOnly(todayDate);

    final overdue = <Todo>[];
    final today = <Todo>[];
    final upcoming = <Todo>[];

    for (final todo in overview.pendingTodos) {
      final startStr = Todo.formatDateOnly(todo.dueDate);
      final endStr = Todo.formatDateOnly(todo.endDate);
      if (endStr.compareTo(todayStr) < 0) {
        overdue.add(todo);
      } else if (startStr.compareTo(todayStr) <= 0 &&
          endStr.compareTo(todayStr) >= 0) {
        today.add(todo);
      } else {
        upcoming.add(todo);
      }
    }

    final upcomingGroups = _groupUpcomingByTime(upcoming, todayDate);

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        // Thanh tóm tắt gọn tối giản + nút mở drawer thành tích
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.xs,
              AppSpacing.xl,
              AppSpacing.md,
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: context.colorScheme.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: semantic.border),
                  ),
                  child: Row(
                    children: [
                      _CompactMetric(
                        label: 'Cần làm',
                        value: '${overview.pendingTodos.length}',
                        color: primary,
                      ),
                      _MetricDivider(color: semantic.border),
                      _CompactMetric(
                        label: 'Hôm nay',
                        value: '${overview.todayDone}/${overview.todayTotal}',
                        color: primary,
                      ),
                      _MetricDivider(color: semantic.border),
                      _CompactMetric(
                        label: 'Quá hạn',
                        value: '${overview.overdueCount}',
                        color: overview.overdueCount > 0
                            ? semantic.danger
                            : semantic.textSecondary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                InkWell(
                  onTap: () => _showAchievementsDrawer(context),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: semantic.subtleSurface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.emoji_events_rounded,
                          size: 16,
                          color: primary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Cấp ${progress.level} • Chuỗi ${progress.currentStreak} ngày • Huy hiệu $unlockedCount/$totalAchievements',
                            style: textTheme.bodySmall?.copyWith(
                              color: semantic.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: semantic.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Danh sách tất cả công việc cần làm
        if (overview.pendingTodos.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 44,
                      color: semantic.textMuted,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Không còn công việc nào cần làm.',
                      style: TextStyle(color: semantic.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          if (overdue.isNotEmpty)
            ..._buildTodoSection(
              context,
              title: 'Quá hạn (${overdue.length})',
              titleColor: semantic.danger,
              todos: overdue,
              isOverdue: true,
            ),
          if (today.isNotEmpty)
            ..._buildTodoSection(
              context,
              title: 'Hôm nay (${today.length})',
              titleColor: primary,
              todos: today,
              isOverdue: false,
            ),
          for (final entry in upcomingGroups.entries)
            ..._buildTodoSection(
              context,
              title: '${entry.key} (${entry.value.length})',
              titleColor: semantic.textSecondary,
              todos: entry.value,
              isOverdue: false,
            ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxxl)),
        ],
      ],
    );
  }

  List<Widget> _buildTodoSection(
    BuildContext context, {
    required String title,
    required Color titleColor,
    required List<Todo> todos,
    required bool isOverdue,
  }) {
    final semantic = context.semanticColors;

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xs,
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: AppTypography.bodySmall,
              fontWeight: FontWeight.w700,
              color: titleColor,
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        sliver: SliverList.builder(
          itemCount: todos.length,
          itemBuilder: (context, index) {
            final todo = todos[index];
            final subtitle = _formatTodoSubtitle(todo);
            final dateLabel = DateFormat('dd/MM').format(todo.dueDate);
            return Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                side: isOverdue
                    ? BorderSide(
                        color: semantic.danger.withAlpha(140),
                        width: 2.0,
                      )
                    : BorderSide.none,
              ),
              child: ListTile(
                dense: true,
                leading: Text(
                  dateLabel,
                  style: TextStyle(
                    fontSize: AppTypography.body,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
                title: Text(
                  todo.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                subtitle: subtitle != null
                    ? Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppTypography.caption,
                          color: isOverdue
                              ? semantic.danger
                              : semantic.textMuted,
                        ),
                      )
                    : null,
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: semantic.textMuted,
                ),
                onTap: () => onFocusTodo(todo),
              ),
            );
          },
        ),
      ),
    ];
  }
}

class _CompactMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _CompactMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: AppTypography.titleMedium,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: AppTypography.caption,
              color: context.semanticColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricDivider extends StatelessWidget {
  final Color color;

  const _MetricDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 28, color: color);
  }
}
