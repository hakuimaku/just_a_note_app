import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/tag.dart';

/// Hiển thị nhóm nhãn theo kiểu bookmark tách làm 2 hàng độc lập:
/// - Hàng trên: tên các nhãn (mỗi tên mang màu của nhãn đó).
/// - Hàng dưới: các hình chữ nhật bookmark đặc màu xếp sát nhau, không bị giãn
///   khoảng cách theo độ dài tên nhãn ở trên.
class NoteTagBookmarks extends StatelessWidget {
  final List<Tag> tags;

  const NoteTagBookmarks({super.key, required this.tags});

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.xs,
          children: tags
              .map(
                (tag) => ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: Text(
                    tag.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: tag.color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < tags.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.xs),
              Container(
                width: 22,
                height: 12,
                decoration: BoxDecoration(
                  color: tags[i].color,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.xs),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
