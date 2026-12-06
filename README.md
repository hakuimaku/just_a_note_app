# Just a Note

Ứng dụng ghi chú và quản lý công việc dành cho Android, phát triển bằng **Flutter** theo mô hình **MVVM (Model–View–ViewModel)** kết hợp **Repository Pattern**. Dự án hỗ trợ hoạt động **offline-first** (lưu trữ cục bộ bằng SQLite) kết hợp các tính năng **online** (xác thực tài khoản Google qua Firebase Auth, cập nhật ngày lễ), giao diện tối giản, tìm kiếm tiếng Việt không dấu, nhắc nhở công việc và gamification.

---

## Tính năng đã hoàn thiện

| Nhóm | Chức năng chính |
| --- | --- |
| **Ghi chú (Notes)** | Tạo, xem, sửa, xóa, ghim ghi chú; đính kèm & xem ảnh; đổi 8 bảng màu nền ghi chú (`NoteColorScheme`); xuất file `.txt` 1 bấm (hỗ trợ chọn ghi đè hoặc tạo tên mới khi trùng). |
| **Nhãn (Tags)** | Tạo, sửa, xóa nhãn tùy chỉnh màu sắc; gắn nhiều nhãn cho ghi chú; lọc ghi chú theo nhãn từ Drawer. |
| **Lưu trữ & Thùng rác** | Vuốt để lưu trữ (`Archive`), chuyển vào thùng rác (`Trash`), khôi phục hoặc xóa vĩnh viễn (tự dọn To-do liên kết). |
| **Công việc (To-do)** | Quản lý công việc theo ngày hoặc nhiều ngày trên lịch (`TableCalendar`), liên kết với ghi chú, hiển thị ngày lễ, tab **Tổng quan** (quá hạn / sắp tới) và thông báo nhắc nhở cục bộ. |
| **XP & Thành tựu** | Tích lũy điểm kinh nghiệm (XP), chuỗi ngày hoàn thành (streak), hệ thống cấp độ và huy hiệu thành tích khi hoàn thành To-do. |
| **Tìm kiếm (Pull-to-Search)** | Kéo xuống ở đầu danh sách (Note và cả 2 tab Todo) để mở thanh tìm kiếm; hỗ trợ tiếng Việt có dấu và không dấu. |
| **Cài đặt & Cá nhân hóa** | Đổi 12 màu nhấn chủ đạo (`AppAccentColor`), chọn thứ tự sắp xếp ghi chú, số dòng xem trước, bật/tắt xác nhận khi xóa, tùy chỉnh thư mục xuất `.txt` (mặc định `Downloads`), thống kê lưu trữ cục bộ. |
| **Tài khoản (Firebase Auth)** | Đăng nhập / đăng xuất bằng tài khoản Google (`firebase_auth`, `google_sign_in`) kèm dialog xác nhận và hiển thị thông tin tài khoản trong Cài đặt. |

---

## Kiến trúc & Cấu trúc thư mục

Dự án áp dụng **MVVM + Repository Pattern + Centralized App Shell (Single Scaffold)**:
- **Centralized App Shell (`lib/ui/app.dart`):** Nơi duy nhất giữ `Scaffold`, quản lý `AppBar`, `AppDrawer`, `body` và `FloatingActionButton`. Các màn hình con chỉ là content widget thuần túy, tránh nested `Scaffold`.
- **Quy ước đặt tên:** Thư mục/file Dart dùng `snake_case`.

```text
lib/
├── core/               # Theme & design tokens (theme/), tiện ích ngày giờ, ảnh, tìm kiếm tiếng Việt
├── debug/              # Dữ liệu mẫu & công cụ debug (chỉ dùng trong chế độ debug)
├── models/             # Note, Tag, Todo, AppSettings, AppScreen, TodoOverview, TodoGamification...
├── repositories/       # DatabaseHelper (SQLite) & các Repository truy xuất dữ liệu cục bộ
├── services/           # AuthService (Firebase/Google), TodoNotificationService (Local Notifications), NoteExportService (Xuất .txt qua MediaStore/SAF)
└── ui/
    ├── app.dart        # App Shell (Single Scaffold)
    ├── app_drawer.dart # Drawer điều hướng & lọc theo nhãn
    ├── app_search_bar.dart # AppSearchBar & PullToSearchContainer
    ├── viewModels/     # Navigation, Note, Tag, Todo, Settings, Auth ViewModels
    └── views/          # note/, todo/, archive/, trash/, settings/, about/
test/                   # Unit test & Widget test (core, models, repositories, services, viewModels, views)
```

---

## Hướng dẫn cài đặt & chạy dự án

### 1. Phiên bản Flutter & Dart (Bắt buộc)
Để tránh xung đột package và lỗi lệch SDK (`pubspec.lock`), dự án quy định phiên bản chuẩn:
- **Flutter:** `3.47.4` (hoặc cấu hình trong `.fvmrc`)
- **Dart SDK:** `^3.13.3`

Khuyến khích sử dụng [FVM (Flutter Version Management)](https://fvm.app/) để đồng bộ môi trường:
```bash
fvm install
fvm use
fvm flutter pub get
```

### 2. Cấu hình file cục bộ (đã ẩn trong `.gitignore`)
- **API ngày lễ (`secrets.json`):** Tạo file `secrets.json` ở thư mục gốc dự án nếu muốn bật tải ngày lễ (hoặc chạy không cần file này).
- **Firebase & Đăng nhập Google (`android/app/`):** Để build Android và chạy Google Sign-In dùng chung SHA-1 của nhóm, đặt 2 file từ nhóm vào đúng vị trí:
  - `android/app/google-services.json`
  - `android/app/debug.keystore` *(tùy chọn cho dev dùng chung chữ ký debug)*

### 3. Lệnh chạy & kiểm thử
```bash
# Cài đặt dependencies
flutter pub get

# Chạy app (nạp biến môi trường từ secrets.json nếu có)
flutter run --dart-define-from-file=secrets.json

# Phân tích tĩnh & chạy toàn bộ unit/widget test
flutter analyze
flutter test
```

---

## Quy định chung

### Quy tắc quản lý `pubspec.yaml` & `pubspec.lock`
- **Không tự ý hạ `environment.sdk`:** Tuyệt đối không chỉnh sửa `sdk` trong `pubspec.yaml` để tương thích với máy cá nhân có phiên bản Flutter cũ. Nếu gặp lỗi SDK, lập trình viên cần nâng cấp Flutter trên máy cá nhân theo chuẩn dự án (`flutter upgrade` hoặc qua `fvm`).
- **Commit độc lập cho dependencies:** Khi thêm, xóa hoặc nâng cấp thư viện (như `flutter_slidable`), phải tạo commit riêng và kiểm tra kỹ `git diff pubspec.yaml pubspec.lock` trước khi commit. Không dùng `git add .` bừa bãi khi commit tính năng UI/Logic.

---

## Hướng dẫn code style (UI & Theme)

Giao diện dự án áp dụng phong cách **minimal monochrome** kết hợp **accent color** có thể đổi trong Cài đặt (`AppAccentColor`, 12 màu trầm cố định). Toàn bộ hệ thống style được tập trung trong `lib/core/theme/`.

### 1. Cấu trúc thư mục `lib/core/theme/`

| File | Vai trò |
| --- | --- |
| `theme.dart` | Barrel file gom export. Mọi màn hình/widget chỉ cần `import 'package:just_a_note_app/core/theme/theme.dart';` (không cần `hide Theme`). |
| `app_tokens.dart` | Chứa các design tokens dạng `abstract final class` với hằng số `static const`: `AppAccentColor`, `AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppIconSize`, `AppInsets`. |
| `app_theme.dart` | Định nghĩa `AppTheme.light(accentColor: ...)`, `AppSemanticColors` (`ThemeExtension`) và `AppThemeContext` (`extension` trên `BuildContext`). |

### 2. Quy tắc khi viết UI mới

- **Không hard-code màu sắc, cỡ chữ, khoảng cách hay bo góc:**
  - Dùng `context.colorScheme` cho màu Material chuẩn (`primary`, `onPrimary`, `surface`, `onSurface`, `outline`...).
  - Dùng `context.semanticColors` cho màu ngữ nghĩa riêng của app (`bodyBackground`, `chromeSurface`, `subtleSurface`, `border`, `textSecondary`, `textMuted`, `danger`, `actionShare`, `actionArchive`, `actionRestore`, `onAction`).
  - Dùng `context.textTheme` (`headlineSmall`, `titleMedium`, `bodyLarge`, `bodyMedium`, `bodySmall`, `labelSmall`) và chỉ `.copyWith(...)` khi cần tinh chỉnh cục bộ.
  - Dùng token kích thước thay vì số rời rạc: `AppSpacing` (`xxs` 2 → `xxxl` 24), `AppRadius` (`xs` 3, `sm` 8, `md` 12, `lg` 16, `xl` 24, `pill` 999), `AppIconSize` (`sm` 18, `md` 20, `lg` 24, `swipeAction` 28, `emptyState` 56) và `AppInsets` (`page`, `listWithFab`, `editor`, `sheet`, `banner`).
- **Tôn trọng màu tương phản và độ mờ:**
  - Khi cần màu chữ/icon trên nền động (như màu nhãn hoặc màu nhấn), dùng `AppColors.onColor(background)` thay vì tự gán `Colors.white` / `Colors.black`.
  - Khi chỉnh độ trong suốt màu, dùng `.withValues(alpha: 0.12)` thay cho `.withOpacity(...)`.
- **Tận dụng cấu hình mặc định của `AppTheme`:**
  - `AppTheme.light` đã cấu hình sẵn style cho `AppBar`, `Card`, `Dialog`, `BottomSheet`, `FloatingActionButton`, `Divider`, `ListTile`, `Switch`, `Checkbox`, `ElevatedButton`, `TextButton`, `InputDecoration`, `SnackBar` (tắt `surfaceTintColor` và không dùng `ColorScheme.fromSeed` để giữ bề mặt trung tính).
  - Không lặp lại `elevation`, `shape`, `backgroundColor` trên `Card`, `AlertDialog`, `ElevatedButton`... nếu không có nhu cầu khác biệt.
  - `InputDecoration` mặc định có nền xám bo góc (phù hợp cho dialog); các ô nhập liệu không viền (như Editor hoặc Search) cần chủ động đặt `filled: false` và `border: InputBorder.none`.
- **Không phá vỡ cấu trúc App Shell & `SnackBar`:**
  - `Scaffold` trong `lib/ui/app.dart` dùng nền `chromeSurface` (cùng màu `AppBar`) và bọc `body` trong `Container` nền `bodyBackground` bo 2 góc trên (`AppRadius.xl`). Màn hình con chỉ trả về nội dung, không tự tạo `Scaffold` hay đặt màu nền đè lên khung này.
  - Khi hiển thị `SnackBar`, nên gọi `clearSnackBars()` trước `showSnackBar(...)` và chỉ định `duration` rõ ràng để tránh dồn hàng đợi thông báo.

### 3. Ví dụ áp dụng

```dart
import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';

class ExampleCard extends StatelessWidget {
  final String title;
  final String subtitle;

  const ExampleCard({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;

    return Card(
      child: Padding(
        padding: AppInsets.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: context.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              style: context.textTheme.bodySmall?.copyWith(
                color: semantic.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```