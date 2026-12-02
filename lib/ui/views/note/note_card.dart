import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/ui/views/note/note_tag_chip.dart';

class NoteCard extends StatelessWidget {
  final Note note;
  final String timeText;
  final VoidCallback onTap;
  final int maxLines;

  const NoteCard({
    super.key,
    required this.note,
    required this.timeText,
    required this.onTap,
    this.maxLines = 3,
  });

  @override
  Widget build(BuildContext context) {
    final title = note.title.trim();
    final content = note.content.trim();
    final hasTitle = title.isNotEmpty;
    final hasContent = content.isNotEmpty;
    final tags = note.tags ?? const [];

    // Card kế thừa elevation, margin, màu nền, viền và bo góc từ `cardTheme` trong AppTheme.
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AppInsets.page,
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
              Text(
                timeText,
                style: context.textTheme.bodySmall?.copyWith(
                  color: context.semanticColors.textMuted,
                ),
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: tags.map((tag) => NoteTagChip(tag: tag)).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
