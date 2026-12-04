import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/ui/views/note/note_tag_chip.dart';

class NoteCard extends StatelessWidget {
  final Note note;
  final String timeText;
  final VoidCallback onTap;
  final int maxLines;
  final ({int done, int total})? todoProgress;

  const NoteCard({
    super.key,
    required this.note,
    required this.timeText,
    required this.onTap,
    this.maxLines = 3,
    this.todoProgress,
  });

  @override
  Widget build(BuildContext context) {
    final title = note.title.trim();
    final content = note.content.trim();
    final hasTitle = title.isNotEmpty;
    final hasContent = content.isNotEmpty;
    final tags = note.tags ?? const [];

    // Khi có nhãn, bỏ padding đáy để các hình chữ nhật bookmark dính sát mép dưới thẻ.
    final cardPadding = tags.isEmpty
        ? AppInsets.page
        : const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            0,
          );

    final scheme = AppColors.noteSchemeOf(note.backgroundColor);
    final hasCustomColor = scheme != null;

    return Card(
      color: scheme?.base,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasTitle)
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleMedium,
                ),
              if (hasTitle && hasContent) const SizedBox(height: AppSpacing.xs),
              if (hasContent)
                Text(
                  content,
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.bodyMedium?.copyWith(
                    height: 1.4,
                    // Không có tiêu đề thì nội dung đóng vai trò tiêu đề -> màu đậm
                    color: hasTitle
                        ? context.semanticColors.textSecondary
                        : context.colorScheme.onSurface,
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      timeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: hasCustomColor
                            ? context.semanticColors.textSecondary
                            : context.semanticColors.textMuted,
                      ),
                    ),
                  ),
                  if (todoProgress != null && todoProgress!.total > 0) ...[
                    const SizedBox(width: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: scheme?.surface ??
                            context.semanticColors.subtleSurface,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.checklist_rounded,
                            size: 13,
                            color: todoProgress!.done == todoProgress!.total
                                ? (scheme?.accent ?? context.colorScheme.primary)
                                : context.semanticColors.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '${todoProgress!.done}/${todoProgress!.total}',
                            style: TextStyle(
                              fontSize: AppTypography.caption,
                              fontWeight: FontWeight.w600,
                              color: todoProgress!.done == todoProgress!.total
                                  ? (scheme?.accent ??
                                        context.colorScheme.primary)
                                  : context.semanticColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                NoteTagChip(tags: tags),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
