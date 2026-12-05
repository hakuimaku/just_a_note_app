/// Tiện ích chuẩn hóa và tìm kiếm chuỗi tiếng Việt không phân biệt hoa/thường và dấu.
const _vietnameseGroups = <(String chars, String replacement)>[
  ('àáạảãâầấậẩẫăằắặẳẵ', 'a'),
  ('èéẹẻẽêềếệểễ', 'e'),
  ('ìíịỉĩ', 'i'),
  ('òóọỏõôồốộổỗơờớợởỡ', 'o'),
  ('ùúụủũưừứựửữ', 'u'),
  ('ỳýỵỷỹ', 'y'),
  ('đ', 'd'),
];

final RegExp _combiningMarksRegex = RegExp(r'[\u0300-\u036f]');

final Map<String, String> _vietnameseCharMap = {
  for (final (chars, replacement) in _vietnameseGroups)
    for (var i = 0; i < chars.length; i++) chars[i]: replacement,
};

/// Chuyển chuỗi về chữ thường, loại bỏ dấu tổ hợp và dấu tiếng Việt (kể cả `đ`).
String normalizeVietnamese(String input) {
  final lowered = input.toLowerCase().replaceAll(_combiningMarksRegex, '');
  final buffer = StringBuffer();
  for (final rune in lowered.runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(_vietnameseCharMap[ch] ?? ch);
  }
  return buffer.toString();
}

/// Kiểm tra [text] có chứa [query] theo chuẩn tiếng Việt không dấu hay không.
bool matchesVietnameseQuery(String text, String query) {
  final normalizedQuery = normalizeVietnamese(query).trim();
  if (normalizedQuery.isEmpty) return true;
  return normalizeVietnamese(text).contains(normalizedQuery);
}
