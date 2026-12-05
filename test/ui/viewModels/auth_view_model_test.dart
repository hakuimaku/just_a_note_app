// Mục đích: Kiểm thử nghiệp vụ quản lý phiên đăng nhập của AuthViewModel,
// gồm trạng thái ban đầu, đăng nhập Google thành công/hủy/lỗi và đăng xuất.

import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/services/auth_service.dart';
import 'package:just_a_note_app/ui/viewModels/auth_view_model.dart';

import '../../fakes/fake_auth_service.dart';

void main() {
  group('AuthViewModel', () {
    const sampleUser = AuthUser(
      uid: 'uid-123',
      email: 'test@example.com',
      displayName: 'Test User',
    );

    test('khởi tạo với người dùng hiện tại và đồng bộ theo stream authStateChanges', () async {
      final service = FakeAuthService(initialUser: sampleUser);
      final vm = AuthViewModel(authService: service);
      addTearDown(() async {
        vm.dispose();
        await service.dispose();
      });

      expect(vm.isSignedIn, isTrue);
      expect(vm.currentUser?.email, 'test@example.com');

      service.emitAuthState(null);
      await Future<void>.delayed(Duration.zero);

      expect(vm.isSignedIn, isFalse);
      expect(vm.currentUser, isNull);
    });

    test('signInWithGoogle thành công cập nhật currentUser và trả về true', () async {
      final service = FakeAuthService()..nextSignInUser = sampleUser;
      final vm = AuthViewModel(authService: service);
      addTearDown(() async {
        vm.dispose();
        await service.dispose();
      });

      final ok = await vm.signInWithGoogle();

      expect(ok, isTrue);
      expect(vm.isSignedIn, isTrue);
      expect(vm.currentUser?.uid, 'uid-123');
      expect(vm.errorMessage, isNull);
      expect(vm.isLoading, isFalse);
      expect(service.signInCalls, 1);
    });

    test('signInWithGoogle khi người dùng hủy trả về false và không báo lỗi', () async {
      final service = FakeAuthService()..nextSignInUser = null;
      final vm = AuthViewModel(authService: service);
      addTearDown(() async {
        vm.dispose();
        await service.dispose();
      });

      final ok = await vm.signInWithGoogle();

      expect(ok, isFalse);
      expect(vm.isSignedIn, isFalse);
      expect(vm.errorMessage, isNull);
      expect(vm.isLoading, isFalse);
    });

    test('signInWithGoogle khi có lỗi gán errorMessage và trả về false', () async {
      final service = FakeAuthService()..signInError = StateError('boom');
      final vm = AuthViewModel(authService: service);
      addTearDown(() async {
        vm.dispose();
        await service.dispose();
      });

      final ok = await vm.signInWithGoogle();

      expect(ok, isFalse);
      expect(vm.isSignedIn, isFalse);
      expect(vm.errorMessage, isNotNull);
      expect(vm.isLoading, isFalse);
    });

    test('signOut xóa currentUser và gọi AuthService.signOut', () async {
      final service = FakeAuthService(initialUser: sampleUser);
      final vm = AuthViewModel(authService: service);
      addTearDown(() async {
        vm.dispose();
        await service.dispose();
      });

      await vm.signOut();

      expect(service.signOutCalls, 1);
      expect(vm.isSignedIn, isFalse);
      expect(vm.currentUser, isNull);
      expect(vm.isLoading, isFalse);
    });
  });
}
