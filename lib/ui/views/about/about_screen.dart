import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/about_info.dart';

class AboutScreen extends StatelessWidget {
  static final Future<AboutInfo> _aboutFuture = AboutInfo.loadFromAsset();

  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return FutureBuilder<AboutInfo>(
      future: _aboutFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return const Center(child: Text('Không thể tải thông tin ứng dụng.'));
        }

        final info = snapshot.data!;
        return SingleChildScrollView(
          padding: AppInsets.page,
          child: Center(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: AppSpacing.xxxl),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: Image.asset(
                    'assets/icon/app_icon.png',
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxxl),
                Text(
                  '${info.appName} (v${info.version})',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium,
                ),
                if (info.description.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    info.description,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
                const Divider(height: 32),
                Text(
                  'Đồ án: ${info.projectName}',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Môn học: ${info.course}',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Giảng viên: ${info.instructor}',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge,
                ),
                const Divider(height: 32),
                Text(
                  'Thành viên nhóm (${info.members.length})',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Card(
                  child: Table(
                    border: TableBorder.symmetric(
                      inside: BorderSide(color: semantic.border),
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
                          color: context.colorScheme.primary,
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
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: context.textTheme.bodyMedium?.copyWith(
          fontWeight: isHeader ? FontWeight.w600 : FontWeight.normal,
          color: isHeader
              ? context.colorScheme.onPrimary
              : context.colorScheme.onSurface,
        ),
      ),
    );
  }
}
