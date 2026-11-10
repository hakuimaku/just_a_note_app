import 'package:flutter/material.dart';
import 'package:just_a_note_app/models/app_screen.dart';

class NavigationViewModel extends ChangeNotifier {
  // Trạng thái màn hình hiện tại, xem trong models/app_screen.dart
  // Mặc định khi mở app là note screen
  AppScreen _currentScreen = AppScreen.note;

  AppScreen get currentScreen => _currentScreen;

  // Chuyển đổi màn hình
  void navigateTo(AppScreen screen) {
    if (_currentScreen == screen) return;

    _currentScreen = screen;
    notifyListeners();
  }
}