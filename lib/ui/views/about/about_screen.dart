import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/core/theme.dart';
import 'package:just_a_note_app/models/about_info.dart';

class AboutScreen extends StatelessWidget {
  static final Future<AboutInfo> _aboutFuture = AboutInfo.loadFromAsset();

  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AboutInfo>(
      future: _aboutFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return const Center(
            child: Text('Không thể tải thông tin ứng dụng.'),
          );
        }

        final info = snapshot.data!;
        return SingleChildScrollView(
          padding: Theme.defaultPadding,
          child: Center(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 24),
                ClipRRect(
                  borderRadius: BorderRadius.circular(Theme.cardRadius),
                  child: Image.asset(
                    'assets/icon/app_icon.png',
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  '${info.appName} (v${info.version})',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: Theme.fontSizeNoteTitle,
                    fontWeight: FontWeight.bold,
                    color: Theme.foregroundColor,
                  ),
                ),
                if (info.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    info.description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: Theme.fontSizeSmall,
                      color: Theme.secondaryTextColor,
                    ),
                  ),
                ],
                const Divider(height: 32, color: Theme.borderColor),
                Text(
                  'Đồ án: ${info.projectName}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'Môn học: ${info.course}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'Giảng viên: ${info.instructor}',
                  textAlign: TextAlign.center,
                ),
                const Divider(height: 32, color: Theme.borderColor),
                Text(
                  'Thành viên nhóm (${info.members.length})',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: Theme.fontSize,
                    fontWeight: FontWeight.bold,
                    color: Theme.foregroundColor,
                  ),
                ),
                const SizedBox(height: 12),
                Table(
                  border: TableBorder.all(
                    color: Theme.borderColor,
                    borderRadius: BorderRadius.circular(Theme.cardRadius),
                  ),
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  columnWidths: const {
                    0: FlexColumnWidth(2.2),
                    1: FlexColumnWidth(1.8),
                    2: FlexColumnWidth(1.5),
                  },
                  children: [
                    TableRow(
                      decoration: BoxDecoration(
                        color: Theme.primaryColor,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(Theme.cardRadius),
                        ),
                      ),
                      children: const [
                        _TableCellText('Họ và tên', isHeader: true),
                        _TableCellText('MSSV', isHeader: true),
                        _TableCellText('Vai trò', isHeader: true),
                      ],
                    ),
                    ...info.members.map(
                      (m) => TableRow(
                        children: [
                          _TableCellText(m.name),
                          _TableCellText(m.studentId),
                          _TableCellText(m.role),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TableCellText extends StatelessWidget {
  final String text;
  final bool isHeader;

  const _TableCellText(this.text, {this.isHeader = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: Theme.fontSizeSmall,
          fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
          color: isHeader ? Theme.backgroundColor : Theme.foregroundColor,
        ),
      ),
    );
  }
}