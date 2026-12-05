// Mục đích: Kiểm thử hàm chuẩn hóa và tìm kiếm chuỗi tiếng Việt không phân biệt hoa/thường và dấu.

import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/core/vietnamese_search.dart';

void main() {
  group('vietnamese_search', () {
    test('normalizeVietnamese bỏ dấu tiếng Việt, chữ đ và chuyển chữ thường', () {
      expect(
        normalizeVietnamese('Học bài ĐỒ ÁN Flutter ở nhà'),
        'hoc bai do an flutter o nha',
      );
      expect(
        normalizeVietnamese('Âm ư ơ ê ô ă đ Đ'),
        'am u o e o a d d',
      );
    });

    test('matchesVietnameseQuery khớp cả khi gõ không dấu hoặc có dấu', () {
      expect(matchesVietnameseQuery('Đi chợ mua rau', 'di cho'), isTrue);
      expect(matchesVietnameseQuery('Đi chợ mua rau', 'đi chợ'), isTrue);
      expect(matchesVietnameseQuery('Đi chợ mua rau', 'MUA RAU'), isTrue);
      expect(matchesVietnameseQuery('Đi chợ mua rau', '   '), isTrue);
      expect(matchesVietnameseQuery('Đi chợ mua rau', 'ngủ trưa'), isFalse);
    });
  });
}
