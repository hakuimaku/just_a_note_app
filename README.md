# Just a Note

Ứng dụng ghi chú dành cho Android, phát triển bằng **Flutter** theo mô hình **MVVM (Model–View–ViewModel)**. Dự án ưu tiên trải nghiệm **offline-first**, giao diện tối giản, khả năng tùy biến và hiệu ứng chuyển động mượt mà.

## Cấu trúc hiện tại

```text
lib/
├── main.dart                      # Điểm bắt đầu chạy app
├── core/
│   └── theme.dart                 # Màu và font dùng chung
├── models/
│   └── note.dart                  # Kiểu dữ liệu Note
└── ui/
    ├── app.dart                   # Màn hình chính, tạo ViewModel
    ├── views/                     # Giao diện người dùng
    │   ├── add_button.dart        # Nút thêm ghi chú
    │   └── list_note_widget.dart  # Danh sách ghi chú
    └── viewModels/                # Quản lý state và thao tác
        └── note_view_model.dart
```

## Plan

Cấu trúc mong muốn:

```text
lib/
├── main.dart
├── core/
│   ├── theme.dart
│   └── animations.dart                 # Dự kiến: hiệu ứng dùng chung
├── models/
│   ├── note.dart
│   ├── task.dart                       # Dự kiến: dữ liệu công việc
│   └── achievement.dart                # Dự kiến: dữ liệu thành tựu
├── ui/
│   ├── app.dart
│   ├── views/
│   │   ├── add_button.dart
│   │   ├── list_note_widget.dart
│   │   ├── note_editor_screen.dart     # Dự kiến: tạo/sửa ghi chú
│   │   ├── task_screen.dart            # Dự kiến: màn hình task
│   │   └── settings_screen.dart        # Dự kiến: cài đặt
│   └── viewModels/
│       ├── note_view_model.dart
│       ├── task_view_model.dart        # Dự kiến
│       └── settings_view_model.dart    # Dự kiến
└── repositories/                       # Dự kiến, chỉ thêm khi lưu dữ liệu
    └── note_repository.dart            # Đọc/ghi ghi chú vào database
```

Quy ước tên thư mục/file Dart sử dụng `snake_case`.

> Repository là gì? Khi mới học, cứ hiểu đó là phần chuyên lấy dữ liệu ra và lưu dữ liệu vào. Ví dụ, ViewModel gọi Repository để lưu Note; Repository mới làm việc với database. Vì app chưa có database, hiện tại chưa cần thư mục này.

Nếu một ngày các thư mục views/ hoặc viewModels/ có quá nhiều file, lúc đó có thể chia nhỏ tiếp theo tính năng. Chưa cần làm chuyện đó lúc này.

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