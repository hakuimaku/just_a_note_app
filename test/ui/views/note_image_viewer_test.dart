import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/note_editor_screen.dart';

import '../../fakes/fake_note_repository.dart';
import '../../fakes/fake_settings_repository.dart';
import '../../fakes/fake_tag_repository.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN', null);
  });

  testWidgets('tap note image opens a zoomable full-screen viewer', (
    tester,
  ) async {
    final settingsVm = SettingsViewModel(repository: FakeSettingsRepository());
    final noteVm = NoteViewModel(
      settingsViewModel: settingsVm,
      repository: FakeNoteRepository(),
    );
    final tagVm = TagViewModel(
      noteViewModel: noteVm,
      repository: FakeTagRepository(),
    );
    addTearDown(() {
      tagVm.dispose();
      noteVm.dispose();
      settingsVm.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: NoteEditorScreen(
          viewModel: noteVm,
          tagViewModel: tagVm,
          settingsViewModel: settingsVm,
          initialImagePath: '/missing-note-image.jpg',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('note_image_preview')));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byTooltip('Đóng ảnh'), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng ảnh'));
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsNothing);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('note_image_preview')), findsNothing);
    expect(find.byType(InteractiveViewer), findsNothing);
  });
}
