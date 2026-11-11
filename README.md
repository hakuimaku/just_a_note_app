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

