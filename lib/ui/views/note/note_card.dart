import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/ui/views/note/note_tag_chip.dart';

import '../../../core/theme.dart';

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

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: Theme.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Theme.cardRadius),
        side: const BorderSide(color: Theme.borderColor),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: Theme.defaultPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasTitle)
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: Theme.fontSizeNoteTitle,
                    fontWeight: FontWeight.bold,
                    color: Theme.foregroundColor,
                  ),
                ),
              if (hasTitle && hasContent) const SizedBox(height: 4),
              if (hasContent)
                Text(
                  content,
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: Theme.fontSizeSmall,
                    height: 1.4,
                    // Không có tiêu đề thì nội dung đóng vai trò tiêu đề -> màu đậm
                    color: hasTitle
                        ? Theme.secondaryTextColor
                        : Theme.foregroundColor,
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                timeText,
                style: const TextStyle(
                  fontSize: Theme.fontSizeCaption,
                  color: Theme.hintColor,
                ),
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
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
