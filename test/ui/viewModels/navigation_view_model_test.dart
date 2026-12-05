// Mục đích: Kiểm thử logic điều hướng màn hình và lọc theo nhãn của NavigationViewModel,
// đảm bảo trạng thái chuyển đổi đúng và không gọi notifyListeners() thừa khi không có thay đổi.

import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/models/app_screen.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/navigation_view_model.dart';

void main() {
  group('NavigationViewModel', () {
    late NavigationViewModel vm;

    // Khởi tạo ViewModel mới trước mỗi test để các test không dính trạng thái của nhau
    setUp(() {
      vm = NavigationViewModel();
    });

    tearDown(() {
      vm.dispose();
    });

    test('mặc định mở ở màn hình Ghi chú và chưa chọn nhãn nào', () {
      expect(vm.currentScreen, AppScreen.note);
      expect(vm.selectedTag, isNull);
    });

    test('chuyển màn hình, xóa nhãn đang chọn và không thông báo thừa khi trạng thái không đổi', () {
      var notifications = 0;
      vm.addListener(() => notifications++);

      // Đang ở màn hình Ghi chú và không lọc nhãn -> gọi lại không được notifyListeners()
      vm.navigateTo(AppScreen.note);
      expect(notifications, 0);

      vm.navigateTo(AppScreen.archive);
      expect(vm.currentScreen, AppScreen.archive);
      expect(vm.selectedTag, isNull);
      expect(notifications, 1);

      vm.navigateTo(AppScreen.archive);
      expect(notifications, 1);
    });

    test('chọn nhãn sẽ chuyển về màn hình Ghi chú và bỏ qua khi chọn trùng nhãn hiện tại', () {
      var notifications = 0;
      vm.addListener(() => notifications++);

      final tag1 = Tag(id: 1, name: 'Công việc');
      final tag2 = Tag(id: 2, name: 'Cá nhân');

      vm.navigateTo(AppScreen.trash);
      notifications = 0;

      vm.selectTag(tag1);
      expect(vm.currentScreen, AppScreen.note);
      expect(vm.selectedTag?.id, 1);
      expect(notifications, 1);

      // Chọn lại đúng nhãn có cùng id -> bỏ qua để tránh rebuild UI thừa
      vm.selectTag(Tag(id: 1, name: 'Công việc'));
      expect(notifications, 1);

      vm.selectTag(tag2);
      expect(vm.selectedTag?.id, 2);
      expect(notifications, 2);

      // Quay về màn hình Ghi chú chính sẽ xóa bộ lọc nhãn đang áp dụng
      vm.navigateTo(AppScreen.note);
      expect(vm.currentScreen, AppScreen.note);
      expect(vm.selectedTag, isNull);
      expect(notifications, 3);
    });

    test('cập nhật, xóa từ khóa tìm kiếm và tự reset khi đổi màn hình hoặc chọn nhãn', () {
      var notifications = 0;
      vm.addListener(() => notifications++);

      vm.setSearchQuery('hoc bai');
      expect(vm.searchQuery, 'hoc bai');
      expect(notifications, 1);

      // Gọi lại đúng giá trị hiện tại -> không notify thừa
      vm.setSearchQuery('hoc bai');
      expect(notifications, 1);

      vm.navigateTo(AppScreen.todo);
      expect(vm.searchQuery, '');
      expect(notifications, 2);

      vm.setSearchQuery('nop bai');
      expect(vm.searchQuery, 'nop bai');
      expect(notifications, 3);

      vm.selectTag(Tag(id: 1, name: 'Học tập'));
      expect(vm.searchQuery, '');
      expect(notifications, 4);

      vm.setSearchQuery('flutter');
      vm.clearSearch();
      expect(vm.searchQuery, '');
      expect(notifications, 6);
    });
  });
}
