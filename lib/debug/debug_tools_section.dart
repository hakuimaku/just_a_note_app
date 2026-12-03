// Widget tách riêng cho Công cụ nhà phát triển trong SettingsScreen.
// Chỉ được render trong nhánh if (kDebugMode) nên bản release sẽ tự động loại bỏ.

import 'package:flutter/material.dart';

import '../core/theme/theme.dart';
import '../ui/viewModels/note_view_model.dart';
import '../ui/viewModels/tag_view_model.dart';
import '../ui/viewModels/todo_view_model.dart';
import '../ui/views/settings/settings_widgets.dart';
import 'debug_data_seeder.dart';

class DebugToolsSection extends StatefulWidget {
  final NoteViewModel noteViewModel;
  final TagViewModel tagViewModel;
  final TodoViewModel todoViewModel;

  const DebugToolsSection({
    super.key,
    required this.noteViewModel,
    required this.tagViewModel,
    required this.todoViewModel,
  });

  @override
  State<DebugToolsSection> createState() => _DebugToolsSectionState();
}

class _DebugToolsSectionState extends State<DebugToolsSection> {
  bool _isSeeding = false;

  Future<void> _handleSeedData() async {
    if (_isSeeding) return;
    setState(() => _isSeeding = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await DebugDataSeeder.seedSampleData();
      await widget.noteViewModel.loadNotes();
      await widget.tagViewModel.loadTags();
      if (!messenger.mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Đã tạo 20 ghi chú và 5 nhãn mẫu để test!'),
            duration: Duration(seconds: 3),
          ),
        );
    } catch (_) {
      if (!messenger.mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Không thể tạo dữ liệu mẫu. Vui lòng thử lại.'),
            duration: Duration(seconds: 3),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isSeeding = false);
      }
    }
  }

  Future<void> _handleSeedTodos() async {
    if (_isSeeding) return;
    setState(() => _isSeeding = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await DebugDataSeeder.seedSampleTodos();
      await widget.todoViewModel.reload();
      if (!messenger.mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Đã tạo 20 công việc mẫu để test!'),
            duration: Duration(seconds: 3),
          ),
        );
    } catch (_) {
      if (!messenger.mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Không thể tạo công việc mẫu. Vui lòng thử lại.'),
            duration: Duration(seconds: 3),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isSeeding = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.colorScheme.primary;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.xxl),
        const SettingsSectionHeader(title: 'Công cụ nhà phát triển (Debug)'),
        const SizedBox(height: AppSpacing.md),
        SettingsGroupCard(
          children: [
            ListTile(
              enabled: !_isSeeding,
              leading: Icon(Icons.science_outlined, color: primary),
              title: Text(
                'Tạo 20 ghi chú và 5 nhãn mẫu',
                style: textTheme.bodyLarge,
              ),
              subtitle: Text(
                'Phủ đủ case Chính, Lưu trữ, Thùng rác, nhãn và sắp xếp tiếng Việt',
                style: textTheme.bodySmall,
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: semantic.textMuted,
              ),
              onTap: _handleSeedData,
            ),
            const Divider(),
            ListTile(
              enabled: !_isSeeding,
              leading: Icon(Icons.checklist_rounded, color: primary),
              title: Text(
                'Tạo 20 công việc mẫu',
                style: textTheme.bodyLarge,
              ),
              subtitle: Text(
                'Phủ đủ case hôm nay, quá khứ, tương lai, tháng khác và trạng thái hoàn thành',
                style: textTheme.bodySmall,
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: semantic.textMuted,
              ),
              onTap: _handleSeedTodos,
            ),
          ],
        ),
      ],
    );
  }
}
