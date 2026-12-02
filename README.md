# Just a Note

Ứng dụng ghi chú dành cho Android, phát triển bằng **Flutter** theo mô hình **MVVM (Model–View–ViewModel)**. Dự án ưu tiên trải nghiệm **offline-first**, giao diện tối giản, khả năng tùy biến và hiệu ứng chuyển động mượt mà.

## Cấu trúc

Dự án áp dụng mô hình **MVVM kết hợp Centralized App Shell Pattern (Single Scaffold)**:
- **MVVM**: Tách bạch Model (`Note`, `Tag`), View (các widget hiển thị trong `ui/views/`) và ViewModel (`NoteViewModel`, `NavigationViewModel`).
- **Centralized App Shell (Single Scaffold)**: `App` (`lib/ui/app.dart`) là nơi duy nhất giữ `Scaffold`, quản lý khung giao diện chung gồm `AppBar`, `AppDrawer`, `body` (thay đổi theo màn hình được chọn) và `floatingActionButton` (hiển thị có điều kiện).
- **Sub-screens**: Các màn hình con (như `NoteScreen`) chỉ đóng vai trò là content widget thuần túy (`body`), không giữ `Scaffold` riêng, tránh lặp lại cấu hình và loại bỏ hoàn toàn hiện tượng nested Scaffold.

Quy ước tên thư mục/file Dart sử dụng `snake_case`.

> Repository là gì? Khi mới học, cứ hiểu đó là phần chuyên lấy dữ liệu ra và lưu dữ liệu vào. Ví dụ, ViewModel gọi Repository để lưu Note; Repository mới làm việc với database. Vì app chưa có database, hiện tại chưa cần thư mục này.

---

## Định hướng tính năng

| Nhóm | Mục tiêu | Trạng thái |
| --- | --- | --- |
| Ghi chú | Tạo, xem, sửa, xóa; quản lý nội dung cơ bản | Đang xây dựng |
| Lưu trữ | Database cục bộ, dùng offline, lưu dữ liệu giữa các lần mở app | Dự kiến |
| Xuất dữ liệu | Xuất ghi chú ra Markdown (`.md`) | Dự kiến |
| Tùy biến ghi chú | Trang trí và thiết lập cách hiển thị từng ghi chú | Dự kiến |
| Task notes | Đánh dấu hoàn thành tác vụ trong ghi chú | Dự kiến |
| XP & thành tựu | Tích lũy kinh nghiệm, hệ thống 10 cấp từ noob đến pro | Dự kiến |
| Theme | Phong cách minimal/monochrome, accent color, Light/Dark/OLED | Dự kiến |
| Animation | Chuyển cảnh mượt, morph transitions và hiệu ứng bo góc khi layer tiếp xúc | Dự kiến |

**Nguyên tắc sản phẩm:** ưu tiên thao tác ghi chú nhanh, ứng dụng nhẹ, giao diện dễ đọc và hoạt động offline. Deploy lên chplay kiếm tiền 🤑

---

## Quy định chung

### Phiên bản Flutter & Dart (Bắt buộc)
Để tránh xung đột package và lỗi lệch SDK (`pubspec.lock`), dự án quy định phiên bản chuẩn:
- **Flutter:** `3.47.4` (hoặc cấu hình trong `.fvmrc`)
- **Dart SDK:** `^3.13.3`

Khuyến khích sử dụng [FVM (Flutter Version Management)](https://fvm.app/) để đồng bộ môi trường:
```bash
# Cài đặt phiên bản Flutter theo cấu hình dự án
fvm install
fvm use

# Chạy lệnh thông qua FVM
fvm flutter pub get
fvm flutter run
```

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


