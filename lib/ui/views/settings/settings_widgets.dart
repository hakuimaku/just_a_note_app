import 'package:flutter/material.dart' hide Theme;

import '../../../core/theme.dart';

// Tiêu đề từng nhóm cài đặt
class SettingsSectionHeader extends StatelessWidget {
  final String title;
  const SettingsSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: Theme.fontSizeCaption,
          fontWeight: FontWeight.bold,
          color: Theme.primaryColor,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

// Khung thẻ bo góc bọc từng nhóm cài đặt
class SettingsGroupCard extends StatelessWidget {
  final List<Widget> children;
  const SettingsGroupCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: Theme.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Theme.cardRadius),
        side: const BorderSide(color: Theme.borderColor),
      ),
      child: Column(children: children),
    );
  }
}

// Ô hiển thị số lượng thống kê nhỏ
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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Theme.backgroundColor,
        borderRadius: BorderRadius.circular(Theme.cardRadius),
        border: Border.all(color: Theme.borderColor),
      ),
      child: Column(
        children: [
          Icon(icon, size: 22, color: Theme.primaryColor),
          const SizedBox(height: 4),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: Theme.fontSizeNoteTitle,
              fontWeight: FontWeight.bold,
              color: Theme.foregroundColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: Theme.fontSizeCaption,
              color: Theme.secondaryTextColor,
            ),
          ),
        ],
      ),
    );
  }
}
