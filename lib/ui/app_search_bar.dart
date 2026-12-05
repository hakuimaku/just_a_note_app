import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';

/// Thanh tìm kiếm đặt ở đầu danh sách khi người dùng kéo xuống.
class AppSearchBar extends StatefulWidget {
  final String query;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final FocusNode? focusNode;
  final bool showCloseButton;

  const AppSearchBar({
    super.key,
    required this.query,
    required this.hintText,
    required this.onChanged,
    required this.onClear,
    this.focusNode,
    this.showCloseButton = false,
  });

  @override
  State<AppSearchBar> createState() => _AppSearchBarState();
}

class _AppSearchBarState extends State<AppSearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.query);
  }

  @override
  void didUpdateWidget(covariant AppSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.query,
        selection: TextSelection.collapsed(offset: widget.query.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;

    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: context.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: semantic.border),
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.md,
              right: AppSpacing.sm,
            ),
            child: Icon(
              Icons.search_rounded,
              size: AppIconSize.sm,
              color: semantic.textMuted,
            ),
          ),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: widget.focusNode,
              onChanged: widget.onChanged,
              textInputAction: TextInputAction.search,
              style: context.textTheme.bodyMedium,
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: context.textTheme.bodyMedium?.copyWith(
                  color: semantic.textMuted,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.md,
                ),
              ),
            ),
          ),
          if (widget.query.isNotEmpty || widget.showCloseButton)
            IconButton(
              tooltip: widget.query.isNotEmpty
                  ? 'Xóa tìm kiếm'
                  : 'Đóng tìm kiếm',
              icon: Icon(
                Icons.close_rounded,
                size: AppIconSize.md,
                color: semantic.textSecondary,
              ),
              onPressed: () {
                _controller.clear();
                widget.onClear();
              },
            )
          else
            const SizedBox(width: AppSpacing.md),
        ],
      ),
    );
  }
}

/// Bọc danh sách cuộn: mặc định ẩn thanh tìm kiếm, kéo xuống ở đầu trang để mở
/// và tự ẩn lại khi cuộn xuống dưới (trừ khi đang có từ khóa tìm kiếm).
class PullToSearchContainer extends StatefulWidget {
  final bool enabled;
  final String query;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;
  final Widget child;

  const PullToSearchContainer({
    super.key,
    required this.enabled,
    required this.query,
    required this.hintText,
    required this.onChanged,
    this.onClear,
    required this.child,
  });

  @override
  State<PullToSearchContainer> createState() => _PullToSearchContainerState();
}

class _PullToSearchContainerState extends State<PullToSearchContainer> {
  static const double _revealThreshold = 32.0;
  static const double _hideScrollOffset = 48.0;

  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchVisible = false;
  double _pullDownDistance = 0.0;

  bool get _effectiveVisible =>
      widget.enabled &&
      widget.onChanged != null &&
      (_isSearchVisible || widget.query.trim().isNotEmpty);

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _revealSearch() {
    setState(() {
      _isSearchVisible = true;
      _pullDownDistance = 0.0;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocusNode.requestFocus();
    });
  }

  void _handleCloseOrClear() {
    if (widget.query.isNotEmpty) {
      (widget.onClear ?? () => widget.onChanged!(''))();
      return;
    }
    _searchFocusNode.unfocus();
    setState(() {
      _isSearchVisible = false;
      _pullDownDistance = 0.0;
    });
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (!widget.enabled || widget.onChanged == null) return false;
    if (notification.depth != 0) return false;

    if (notification is OverscrollNotification) {
      if (notification.overscroll < 0 && !_isSearchVisible) {
        final nextDistance = _pullDownDistance + (-notification.overscroll);
        if (nextDistance >= _revealThreshold) {
          _revealSearch();
        } else {
          setState(() => _pullDownDistance = nextDistance);
        }
      } else if (notification.overscroll > 0 && _pullDownDistance > 0) {
        setState(() => _pullDownDistance = 0.0);
      }
    } else if (notification is ScrollUpdateNotification) {
      final pixels = notification.metrics.pixels;
      if (pixels < 0 && !_isSearchVisible) {
        final distance = -pixels;
        if (distance >= _revealThreshold) {
          _revealSearch();
        } else {
          setState(() => _pullDownDistance = distance);
        }
      } else if (pixels > _hideScrollOffset &&
          _isSearchVisible &&
          widget.query.trim().isEmpty) {
        _searchFocusNode.unfocus();
        setState(() => _isSearchVisible = false);
      }
    } else if (notification is ScrollEndNotification) {
      if (_pullDownDistance > 0) {
        setState(() => _pullDownDistance = 0.0);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final pullProgress =
        (_pullDownDistance / _revealThreshold).clamp(0.0, 1.0);
    final showPullHint =
        widget.enabled && !_effectiveVisible && pullProgress > 0.05;

    return Column(
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _effectiveVisible
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.xs,
                    AppSpacing.xl,
                    AppSpacing.sm,
                  ),
                  child: AppSearchBar(
                    query: widget.query,
                    hintText: widget.hintText,
                    focusNode: _searchFocusNode,
                    showCloseButton: true,
                    onChanged: widget.onChanged!,
                    onClear: _handleCloseOrClear,
                  ),
                )
              : (showPullHint
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        child: Opacity(
                          opacity: pullProgress,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: AppIconSize.sm,
                                color: semantic.textMuted,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                'Kéo xuống để tìm kiếm',
                                style: context.textTheme.bodySmall?.copyWith(
                                  color: semantic.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : const SizedBox(width: double.infinity, height: 0)),
        ),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: _handleScrollNotification,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
