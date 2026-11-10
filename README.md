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
