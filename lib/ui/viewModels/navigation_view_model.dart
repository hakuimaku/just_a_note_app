import 'package:flutter/material.dart';
import 'package:just_a_note_app/models/app_screen.dart';
import 'package:just_a_note_app/models/tag.dart';

class NavigationViewModel extends ChangeNotifier {
  // Trạng thái màn hình hiện tại, xem trong models/app_screen.dart
  // Mặc định khi mở app là note screen
  AppScreen _currentScreen = AppScreen.note;

  AppScreen get currentScreen => _currentScreen;

  // Tag được chọn để lọc note, null là không lọc
  Tag? _selectedTag;
  Tag? get selectedTag => _selectedTag;

  // Chuyển đổi màn hình
  void navigateTo(AppScreen screen) {
    if (_currentScreen == screen && _selectedTag == null) return;

    _currentScreen = screen;
    _selectedTag = null;
    notifyListeners();
  }

  // Chuyển màn hình note screen theo tag
  void selectTag(Tag tag) {
    if (_currentScreen == AppScreen.note && _selectedTag?.id == tag.id) return;

    _currentScreen = AppScreen.note;
    _selectedTag = tag;
    notifyListeners();
  }
}
