import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/app_screen.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/repositories/database_helper.dart';
import 'package:just_a_note_app/repositories/note_repository.dart';
import 'package:just_a_note_app/repositories/settings_repository.dart';
import 'package:just_a_note_app/repositories/tag_repository.dart';
import 'package:just_a_note_app/repositories/todo_gamification_repository.dart';
import 'package:just_a_note_app/repositories/todo_repository.dart';
import 'package:just_a_note_app/services/todo_notification_service.dart';
import 'package:just_a_note_app/ui/app_drawer.dart';
import 'package:just_a_note_app/ui/viewModels/navigation_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/about/about_screen.dart';
import 'package:just_a_note_app/ui/views/archive/archive_screen.dart';
import 'package:just_a_note_app/ui/views/note/add_button.dart';
import 'package:just_a_note_app/ui/views/note/note_list_app_bar.dart';
import 'package:just_a_note_app/ui/views/note/note_screen.dart';
import 'package:just_a_note_app/ui/views/settings/settings_screen.dart';
import 'package:just_a_note_app/ui/views/trash/trash_screen.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/todo/todo_screen.dart';
import 'package:just_a_note_app/ui/viewModels/auth_view_model.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final NavigationViewModel _navigationViewModel;

  // Mỗi screen sẽ có một ViewModel riêng, ví dụ NoteScreen sẽ có NoteViewModel, TodoScreen sẽ có TodoViewModel, ...
  late final NoteViewModel _noteViewModel;
  late final TagViewModel _tagViewModel;
  late final TodoViewModel _todoViewModel;
  late final SettingsViewModel _settingsViewModel;
  late final TodoNotificationService _todoNotificationService;
  late final AuthViewModel _authViewModel;

  AppAccentColor? _cachedAccentColor;
  ThemeData? _cachedTheme;

  ThemeData _themeFor(AppAccentColor accentColor) {
    if (_cachedAccentColor != accentColor || _cachedTheme == null) {
      _cachedAccentColor = accentColor;
      _cachedTheme = AppTheme.light(accentColor: accentColor.color);
    }
    return _cachedTheme!;
  }

  @override
  void initState() {
    super.initState();
    _navigationViewModel = NavigationViewModel();
    _authViewModel = AuthViewModel();
    final dbHelper = DatabaseHelper.instance;

    // Khởi tạo SettingsViewModel trước làm nguồn dữ liệu cài đặt duy nhất
    _settingsViewModel = SettingsViewModel(
      repository: SettingsRepository(dbHelper: dbHelper),
    );

    _todoNotificationService = TodoNotificationService();

    _todoViewModel = TodoViewModel(
      settingsViewModel: _settingsViewModel,
      repository: TodoRepository(dbHelper: dbHelper),
      gamificationRepository: TodoGamificationRepository(dbHelper: dbHelper),
      notificationService: _todoNotificationService,
    );

    _initNotifications();

    _noteViewModel = NoteViewModel(
      repository: NoteRepository(dbHelper: dbHelper),
      onNotesPermanentlyDeleted: _todoViewModel.reload,
    );

    _navigationViewModel.addListener(_noteViewModel.clearSelection);

    // Khởi tạo TagViewModel, truyền vào NoteViewModel để TagViewModel có thể truy cập danh sách note
    _tagViewModel = TagViewModel(
      noteViewModel: _noteViewModel,
      repository: TagRepository(dbHelper: dbHelper),
    );
  }

  Future<void> _initNotifications() async {
    await _todoNotificationService.init(onSelectTodo: _handleNotificationTap);
    if (!mounted) return;
    await _todoViewModel.syncAllNotifications();
  }

  Future<void> _handleNotificationTap(String todoId) async {
    if (!mounted) return;
    _navigationViewModel.navigateTo(AppScreen.todo);
    await _todoViewModel.focusTodoById(todoId);
  }

  @override
  void dispose() {
    _navigationViewModel.dispose();

    // Dispose screen, nhớ bỏ vào đây
    _noteViewModel.dispose();
    _tagViewModel.dispose();
    _todoViewModel.dispose();
    _settingsViewModel.dispose();

    super.dispose();
  }

  // Hàm để lấy tiêu đề cho app dựa trên AppScreen
  String _getScreenTitle(AppScreen screen, {Tag? selectedTag}) {
    switch (screen) {
      case AppScreen.note:
        return selectedTag != null ? selectedTag.name : 'Ghi chú';
      case AppScreen.todo:
        return 'Công việc';
      case AppScreen.archive:
        return 'Lưu trữ';
      case AppScreen.trash:
        return 'Thùng rác';
      case AppScreen.settings:
        return 'Cài đặt';
      case AppScreen.about:
        return 'Thông tin ứng dụng';
    }
  }

  void _openTodoScreen([Todo? todo]) {
    _navigationViewModel.navigateTo(AppScreen.todo);
    if (todo != null) {
      _todoViewModel.focusTodo(todo);
    }
  }

  // Xây dựng màn hình dựa trên AppScreen
  // Làm screen nào thì return screen đó, chưa làm thì return placeholder
  Widget _buildScreen(
    AppScreen screen, {
    Tag? selectedTag,
    required String searchQuery,
  }) {
    switch (screen) {
      case AppScreen.note:
        return NoteScreen(
          viewModel: _noteViewModel,
          tagViewModel: _tagViewModel,
          settingsViewModel: _settingsViewModel,
          todoViewModel: _todoViewModel,
          onOpenTodoScreen: _openTodoScreen,
          selectedTag: selectedTag,
          searchQuery: searchQuery,
          onSearchChanged: _navigationViewModel.setSearchQuery,
          onClearSearch: _navigationViewModel.clearSearch,
        );
      case AppScreen.todo:
        return TodoScreen(
          viewModel: _todoViewModel,
          noteViewModel: _noteViewModel,
          tagViewModel: _tagViewModel,
          settingsViewModel: _settingsViewModel,
          searchQuery: searchQuery,
          onSearchChanged: _navigationViewModel.setSearchQuery,
          onClearSearch: _navigationViewModel.clearSearch,
        );
      case AppScreen.archive:
        return ArchiveScreen(
          viewModel: _noteViewModel,
          tagViewModel: _tagViewModel,
          settingsViewModel: _settingsViewModel,
          todoViewModel: _todoViewModel,
          onOpenTodoScreen: _openTodoScreen,
        );
      case AppScreen.trash:
        return TrashScreen(
          viewModel: _noteViewModel,
          settingsViewModel: _settingsViewModel,
          todoViewModel: _todoViewModel,
        );

      case AppScreen.settings:
        return SettingsScreen(
          settingsViewModel: _settingsViewModel,
          noteViewModel: _noteViewModel,
          tagViewModel: _tagViewModel,
          todoViewModel: _todoViewModel,
          authViewModel: _authViewModel,
        );

      case AppScreen.about:
        return AboutScreen();
    }
  }

  // FloatingActionButton dựa theo màn hình hiện tại
  Widget? _buildFloatingActionButton(AppScreen screen) {
    switch (screen) {
      case AppScreen.note:
        return AddButton(
          viewModel: _noteViewModel,
          tagViewModel: _tagViewModel,
          settingsViewModel: _settingsViewModel,
          todoViewModel: _todoViewModel,
          onOpenTodoScreen: _openTodoScreen,
        );
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settingsViewModel,
      builder: (context, child) {
        return MaterialApp(
          title: 'Just a Note App',
          theme: _themeFor(_settingsViewModel.settings.accentColor),
          home: child,
          debugShowCheckedModeBanner: false,
        );
      },
      // Đặt Scaffold trong child của ListenableBuilder để context nằm dưới MaterialApp
      // và không rebuild toàn bộ Scaffold khi chỉ đổi ThemeData.
      child: ListenableBuilder(
        listenable: Listenable.merge([_navigationViewModel, _tagViewModel]),
        builder: (context, _) {
          final currentScreen = _navigationViewModel.currentScreen;
          final rawSelectedTag = _navigationViewModel.selectedTag;
          final selectedTag = rawSelectedTag == null
              ? null
              : _tagViewModel.tags
                    .where((t) => t.id == rawSelectedTag.id)
                    .firstOrNull;
          final searchQuery = _navigationViewModel.searchQuery;

          return Scaffold(
            // TodoScreen không có TextField trực tiếp; tắt resize để TableCalendar không bị relayout khi bàn phím mở trên modal
            resizeToAvoidBottomInset: currentScreen != AppScreen.todo,
            appBar: currentScreen == AppScreen.note
                ? NoteListAppBar(
                    title: _getScreenTitle(
                      currentScreen,
                      selectedTag: selectedTag,
                    ),
                    viewModel: _noteViewModel,
                    tagViewModel: _tagViewModel,
                    settingsViewModel: _settingsViewModel,
                    todoViewModel: _todoViewModel,
                  )
                : AppBar(
                    title: Text(
                      _getScreenTitle(currentScreen, selectedTag: selectedTag),
                    ),
                  ),
            drawer: AppDrawer(
              currentScreen: currentScreen,
              onNavigate: _navigationViewModel.navigateTo,
              tagViewModel: _tagViewModel,
              selectedTag: selectedTag,
              onSelectTag: _navigationViewModel.selectTag,
            ),
            // Bọc body trong Container bo 2 góc trên + clipBehavior.antiAlias:
            // Scaffold phía sau mang màu AppBar nên 2 góc ngoài lộ đúng màu AppBar.
            body: Container(
              width: double.infinity,
              height: double.infinity,
              padding: const EdgeInsets.only(top: AppSpacing.md),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: context.semanticColors.bodyBackground,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xl),
                ),
              ),
              child: _buildScreen(
                currentScreen,
                selectedTag: selectedTag,
                searchQuery: searchQuery,
              ),
            ),
            floatingActionButton: _buildFloatingActionButton(currentScreen),
          );
        },
      ),
    );
  }
}
