import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';

class SettingsSectionHeader extends StatelessWidget {
  final String title;
  const SettingsSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.xs),
      child: Text(
        title.toUpperCase(),
        style: context.textTheme.labelSmall?.copyWith(
          color: context.colorScheme.primary,
        ),
      ),
    );
  }
}

class SettingsGroupCard extends StatelessWidget {
  final List<Widget> children;
  const SettingsGroupCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(child: Column(children: children));
  }
}

class SettingsStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;

  const SettingsStatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.lg,
          horizontal: AppSpacing.md,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: AppIconSize.lg,
              color: context.colorScheme.primary,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text('$count', style: context.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsAccentColorTile extends StatelessWidget {
  final AppAccentColor selectedColor;
  final ValueChanged<AppAccentColor> onSelected;

  const SettingsAccentColorTile({
    super.key,
    required this.selectedColor,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.palette_outlined, color: context.colorScheme.primary),
              const SizedBox(width: AppSpacing.xl),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Màu nhấn ứng dụng', style: textTheme.bodyLarge),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(selectedColor.label, style: textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Column(
            children: [
              for (
                int row = 0;
                row < AppAccentColor.values.length;
                row += 6
              ) ...[
                if (row > 0) const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final preset
                        in AppAccentColor.values.skip(row).take(6))
                      _AccentColorSwatch(
                        preset: preset,
                        isSelected: preset == selectedColor,
                        onTap: () => onSelected(preset),
                      ),
                    for (
                      int pad = AppAccentColor.values.skip(row).take(6).length;
                      pad < 6;
                      pad++
                    )
                      const SizedBox(width: 40, height: 40),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _AccentColorSwatch extends StatelessWidget {
  final AppAccentColor preset;
  final bool isSelected;
  final VoidCallback onTap;

  const _AccentColorSwatch({
    required this.preset,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: preset.label,
      child: Semantics(
        label: preset.label,
        selected: isSelected,
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 40,
              height: 40,
              // Tạo viền ngoài tách nền trắng để trạng thái đang chọn vẫn rõ
              // ngay cả với màu Đen mực (#141414) trùng màu chữ chính.
              padding: isSelected ? const EdgeInsets.all(3) : EdgeInsets.zero,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: isSelected
                    ? Border.all(color: preset.color, width: 2)
                    : null,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: preset.color,
                  shape: BoxShape.circle,
                ),
                child: isSelected
                    ? Icon(
                        Icons.check,
                        color: AppColors.onColor(preset.color),
                        size: AppIconSize.sm,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
