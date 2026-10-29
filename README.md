# just_a_note_app

## Kiến trúc MVVM

### `core/`: thứ dùng chung toàn app

Chứa những thứ **không thuộc riêng tính năng nào** và không chứa logic nghiệp vụ:
- `theme/`: màu, font, light/dark theme
- `constants/`: chuỗi, kích thước, key cố định
- `utils/`: hàm tiện ích (định dạng ngày, debounce cho ô tìm kiếm...)

Quy tắc: `core` không import từ `domain`, `data` hay `ui`. Các tầng khác thì import `core` thoải mái.

### `domain/`: "app này làm gì"

Phần lõi, **thuần Dart**, không phụ thuộc Flutter, drift hay bất kỳ thư viện nào.
- `models/note.dart`: class `Note` (id, title, content, color, isPinned...). Đây là model mà cả app dùng, không phải class do drift sinh ra.
- `repositories/note_repository.dart`: **interface** (abstract class) khai báo các thao tác: `watchNotes`, `save`, `moveToTrash`...

`domain` chỉ nói *cần làm gì*, không nói *làm bằng cách nào*. Nhờ vậy ViewModel chỉ phụ thuộc vào interface, và có thể thay Fake/drift/sqflite mà không sửa gì ở trên.

### `data/`: "lưu và lấy dữ liệu bằng cách nào"

Cài đặt cụ thể cho các interface của `domain`:
- `local/app_database.dart`: định nghĩa bảng, kết nối drift, migration. Sinh ra các class như `NoteRow`/`NotesCompanion` (file `.g.dart`).
- `repositories/note_repository_impl.dart`: implement `NoteRepository`, gọi drift để truy vấn, rồi **chuyển đổi** `NoteRow` ↔ `Note` (mapping).

Đây là nơi duy nhất biết đến SQLite. Nếu sau này thêm sync cloud, bạn thêm `data/remote/` ở đây.

### `ui/`: "người dùng thấy và tương tác gì"

Chia theo **màn hình/tính năng**, mỗi thư mục gồm View + ViewModel:
- `*_screen.dart` (**View**): widget, chỉ vẽ giao diện và gửi sự kiện cho ViewModel. Không chứa logic, không gọi DB.
- `*_viewmodel.dart` (**ViewModel**): giữ state (danh sách ghi chú, từ khóa tìm kiếm, trạng thái loading), gọi `NoteRepository`, rồi `notifyListeners()` để View vẽ lại.

### Hướng phụ thuộc

```
ui  →  domain  ←  data
 ↘      ↓      ↙
       core
```

- `ui` và `data` đều phụ thuộc vào `domain`, nhưng **không biết nhau**.
- `domain` không phụ thuộc ai (ngoại trừ có thể dùng tiện ích nhỏ từ `core`).

Ví dụ luồng khi người dùng bấm ghim ghi chú: `NotesListScreen` gọi `viewModel.togglePin(id)` → ViewModel gọi `repository.togglePin(id)` (interface ở `domain`) → `NoteRepositoryImpl` (ở `data`) chạy lệnh `UPDATE` qua drift → drift phát stream mới → ViewModel nhận danh sách mới → View vẽ lại.