// Hiện tag của note
import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/models/tag.dart';

import '../../../core/theme.dart';

class NoteTagChip extends StatelessWidget {
  final Tag tag;

  const NoteTagChip({super.key, required this.tag});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: tag.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              tag.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: Theme.fontSizeCaption,
                color: Theme.foregroundColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}