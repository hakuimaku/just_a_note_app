import 'dart:io';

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
  final VoidCallback? onTogglePin;

  const NoteCard({
    super.key,
    required this.note,
    required this.timeText,
    required this.onTap,
    this.maxLines = 3,
    this.todoProgress,
    this.onTogglePin,
  });

  @override
  Widget build(BuildContext context) {
    final title = note.title.trim();
    final content = note.content.trim();
    final hasTitle = title.isNotEmpty;
    final hasContent = content.isNotEmpty;
    final imagePath = note.imagePath;
    final hasImage = imagePath != null && imagePath.isNotEmpty;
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (hasTitle)
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.titleMedium,
                          ),
                        if (hasTitle && hasContent)
                          const SizedBox(height: AppSpacing.xs),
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
                      ],
                    ),
                  ),
                  if (hasImage) ...[
                    const SizedBox(width: AppSpacing.md),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: Image.file(
                        File(imagePath),
                        width: 68,
                        height: 68,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 68,
                          height: 68,
                          color: context.semanticColors.subtleSurface,
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: context.semanticColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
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
                  if (onTogglePin != null || note.isPinned) ...[
                    const SizedBox(width: AppSpacing.sm),
                    InkWell(
                      onTap: onTogglePin,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        child: Icon(
                          note.isPinned
                              ? Icons.push_pin
                              : Icons.push_pin_outlined,
                          size: AppIconSize.sm,
                          color: note.isPinned
                              ? context.colorScheme.primary
                              : context.semanticColors.textMuted,
                        ),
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
