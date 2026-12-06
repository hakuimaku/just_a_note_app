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
  final bool isGrid;

  const NoteCard({
    super.key,
    required this.note,
    required this.timeText,
    required this.onTap,
    this.maxLines = 3,
    this.todoProgress,
    this.onTogglePin,
    this.isGrid = false,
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

    final pad = isGrid ? AppSpacing.lg : AppSpacing.xl;
    // Khi có nhãn, bỏ padding đáy để các hình chữ nhật bookmark dính sát mép dưới thẻ.
    final cardPadding = tags.isEmpty
        ? EdgeInsets.all(pad)
        : EdgeInsets.fromLTRB(pad, pad, pad, 0);

    final scheme = AppColors.noteSchemeOf(note.backgroundColor);
    final hasCustomColor = scheme != null;
    final hasTodoProgress = todoProgress != null && todoProgress!.total > 0;

    final todoBadge = hasTodoProgress
        ? Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: scheme?.surface ?? context.semanticColors.subtleSurface,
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
                        ? (scheme?.accent ?? context.colorScheme.primary)
                        : context.semanticColors.textSecondary,
                  ),
                ),
              ],
            ),
          )
        : null;

    return Card(
      color: scheme?.base,
      shape: note.isPinned
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              side: BorderSide(
                color:
                    scheme?.border ??
                    context.colorScheme.primary.withValues(alpha: 0.28),
                width: 1.2,
              ),
            )
          : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasImage)
              Image.file(
                File(imagePath),
                width: double.infinity,
                height: isGrid ? 110 : 150,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  height: isGrid ? 80 : 100,
                  color:
                      scheme?.surface ?? context.semanticColors.subtleSurface,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.broken_image,
                    color: context.semanticColors.textMuted,
                  ),
                ),
              ),
            Padding(
              padding: cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasTitle)
                    Text(
                      title,
                      maxLines: isGrid ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: isGrid
                          ? context.textTheme.titleMedium?.copyWith(
                              fontSize: AppTypography.body,
                            )
                          : context.textTheme.titleMedium,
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
                        fontSize: isGrid ? AppTypography.bodySmall : null,
                        color: hasTitle
                            ? context.semanticColors.textSecondary
                            : context.colorScheme.onSurface,
                      ),
                    ),
                  if (isGrid && todoBadge != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: todoBadge,
                    ),
                  ],
                  if (hasTitle || hasContent || (isGrid && todoBadge != null))
                    SizedBox(height: isGrid ? AppSpacing.sm : AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          timeText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodySmall?.copyWith(
                            fontSize: isGrid ? AppTypography.caption : null,
                            color: hasCustomColor
                                ? context.semanticColors.textSecondary
                                : context.semanticColors.textMuted,
                          ),
                        ),
                      ),
                      if (!isGrid && todoBadge != null) ...[
                        const SizedBox(width: AppSpacing.md),
                        todoBadge,
                      ],
                      if (onTogglePin != null || note.isPinned) ...[
                        const SizedBox(width: AppSpacing.xs),
                        InkWell(
                          onTap: onTogglePin,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.xs),
                            child: Icon(
                              note.isPinned
                                  ? Icons.push_pin_rounded
                                  : Icons.push_pin_outlined,
                              size: isGrid ? 16 : AppIconSize.sm,
                              color: note.isPinned
                                  ? (scheme?.accent ??
                                        context.colorScheme.primary)
                                  : context.semanticColors.textMuted.withValues(
                                      alpha: 0.7,
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (tags.isNotEmpty) ...[
                    SizedBox(height: isGrid ? AppSpacing.md : AppSpacing.lg),
                    NoteTagChip(tags: tags),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
