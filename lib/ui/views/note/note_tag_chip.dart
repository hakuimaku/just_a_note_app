import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/tag.dart';

/// Hiển thị nhóm nhãn theo kiểu bookmark tách làm 2 hàng độc lập:
/// - Hàng trên: tên các nhãn (mỗi tên mang màu của nhãn đó).
/// - Hàng dưới: các hình chữ nhật bookmark đặc màu xếp sát nhau, không bị giãn
///   khoảng cách theo độ dài tên nhãn ở trên.
class NoteTagChip extends StatelessWidget {
  final List<Tag> tags;

  const NoteTagChip({super.key, required this.tags});

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.sm,
      children: [
        for (final tag in tags)
        IntrinsicWidth(
          child:Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children:[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child:Text(
                  tag.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:context.textTheme.bodySmall?.copyWith(
                    color: tag.color,
                    fontWeight: FontWeight.w600
                )
              ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Container(
                height: 10,
                decoration: BoxDecoration(
                  color: tag.color,
                  borderRadius: const BorderRadius.vertical(top:Radius.circular(AppRadius.xs)),
                ),
              )
            ],
          )
        )
      ],
    );
  }
}
