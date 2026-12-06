import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/services/note_export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NoteExportService formatting & filename', () {
    test('formatNoteText ghép tiêu đề và nội dung đúng định dạng', () {
      expect(
        NoteExportService.formatNoteText(
          title: '  Họp nhóm  ',
          content: '  Nội dung buổi họp  ',
        ),
        'Họp nhóm\n\nNội dung buổi họp',
      );
      expect(
        NoteExportService.formatNoteText(title: 'Chỉ có tiêu đề', content: ' '),
        'Chỉ có tiêu đề',
      );
      expect(
        NoteExportService.formatNoteText(title: '', content: 'Chỉ có nội dung'),
        'Chỉ có nội dung',
      );
      expect(
        NoteExportService.formatNoteText(title: '   ', content: '\n\t'),
        '',
      );
    });

    test('buildFileName làm sạch ký tự đặc biệt và xử lý tiêu đề rỗng', () {
      expect(
        NoteExportService.buildFileName('Báo cáo 12/06: A*B?C<>|"\\'),
        'Báo cáo 12 06 A B C.txt',
      );
      expect(
        NoteExportService.buildFileName('Ghi chú.txt'),
        'Ghi chú.txt',
      );
      expect(
        NoteExportService.buildFileName(
          '   ',
          now: DateTime(2026, 12, 6, 8, 5, 9),
        ),
        'ghi_chu_20261206_080509.txt',
      );
    });

    test('buildFileName giới hạn độ dài tên file tối đa 60 ký tự', () {
      final longTitle = 'a' * 80;
      final fileName = NoteExportService.buildFileName(longTitle);
      expect(fileName, '${'a' * 60}.txt');
    });
  });

  group('NoteExportService MethodChannel integration', () {
    const testChannel = MethodChannel('test/note_export');
    late List<MethodCall> calls;
    late NoteExportService service;

    setUp(() {
      calls = <MethodCall>[];
      service = NoteExportService(channel: testChannel, useNativeChannel: true);
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, null);
    });

    test('exportNote chặn ghi chú trống', () async {
      await expectLater(
        () => service.exportNote(title: ' ', content: ''),
        throwsA(isA<NoteExportException>()),
      );
    });

    test('exportNote gọi native với Downloads mặc định và xử lý trùng tên', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, (call) async {
        calls.add(call);
        final args = Map<String, dynamic>.from(call.arguments as Map);
        final strategy = args['conflictStrategy'] as String;
        if (strategy == 'ask') {
          return {'status': 'exists', 'fileName': args['fileName']};
        }
        if (strategy == 'rename') {
          return {'status': 'written', 'fileName': 'Ghi chú (1).txt'};
        }
        return {'status': 'written', 'fileName': args['fileName']};
      });

      final first = await service.exportNote(
        title: 'Ghi chú',
        content: 'Nội dung',
      );
      expect(first.status, NoteExportStatus.exists);
      expect(first.fileName, 'Ghi chú.txt');
      expect(first.destinationLabel, 'Downloads');

      final renamed = await service.exportNote(
        title: 'Ghi chú',
        content: 'Nội dung',
        conflictStrategy: ExportConflictStrategy.rename,
        overrideFileName: first.fileName,
      );
      expect(renamed.status, NoteExportStatus.written);
      expect(renamed.fileName, 'Ghi chú (1).txt');
      expect(calls.length, 2);
      expect((calls.first.arguments as Map)['treeUri'], isNull);
    });

    test('exportNote chuyển đổi PERMISSION_REVOKED thành NoteExportException', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, (call) async {
        throw PlatformException(
          code: 'PERMISSION_REVOKED',
          message: 'Mất quyền ghi thư mục.',
        );
      });

      await expectLater(
        () => service.exportNote(
          title: 'Test',
          content: 'Body',
          directoryUri: 'content://tree/custom',
          directoryLabel: 'Documents/Notes',
        ),
        throwsA(
          isA<NoteExportException>().having(
            (e) => e.isPermissionRevoked,
            'isPermissionRevoked',
            isTrue,
          ),
        ),
      );
    });

    test('pickExportDirectory trả về uri và label hoặc null khi hủy', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, (call) async {
        return {
          'uri': 'content://com.android.externalstorage.documents/tree/primary%3ANotes',
          'label': 'Notes',
        };
      });

      final picked = await service.pickExportDirectory();
      expect(picked, isNotNull);
      expect(picked!.label, 'Notes');

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, (call) async => null);
      expect(await service.pickExportDirectory(), isNull);
    });
  });
}
