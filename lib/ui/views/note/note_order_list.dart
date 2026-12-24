import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';

class NoteOrderList extends StatefulWidget {
  const NoteOrderList({
    super.key,
    required this.viewModel,
    required this.notes,
    required this.allowMove,
    required this.cardBuilder,
    required this.feedbackBuilder,
  });

  final NoteViewModel viewModel;
  final List<Note> notes;
  final bool allowMove;
  final Widget Function(BuildContext, Note, bool) cardBuilder;
  final Widget Function(Note) feedbackBuilder;

  @override
  State<NoteOrderList> createState() => _NoteOrderListState();
}

typedef _Row = ({Note? note, bool pinned, int index});
typedef _Slot = ({bool pinned, int index, double y});

class _NoteOrderListState extends State<NoteOrderList> {
  final _scroll = ScrollController();
  final _sliverKey = GlobalKey();
  Timer? _hover;
  Timer? _autoScroll;
  int? _heldRow;
  final _position = ValueNotifier<Offset>(Offset.zero);
  Offset? _pointer;
  late Offset _grab;
  late Size _cardSize;
  late bool _emptyPinned;
  _Slot? _slot;
  bool _compact = false;
  late List<_Row> _rows;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _buildRows();
  }

  @override
  void didUpdateWidget(NoteOrderList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_heldRow != null &&
        (!widget.allowMove ||
            oldWidget.notes.length != widget.notes.length ||
            oldWidget.notes.asMap().entries.any(
              (e) =>
                  e.value.id != widget.notes[e.key].id ||
                  e.value.isPinned != widget.notes[e.key].isPinned,
            ))) {
      _resetDrag();
    }
    _hover?.cancel();
    _buildRows();
  }

  void _buildRows() {
    _selectedId = widget.viewModel.selectedNote?.id;
    _emptyPinned = !widget.notes.any((note) => note.isPinned);
    _rows = [
      for (final pinned in [true, false]) ...[
        (note: null, pinned: pinned, index: 0),
        for (final (index, note)
            in widget.notes.where((n) => n.isPinned == pinned).indexed)
          (note: note, pinned: pinned, index: index),
      ],
    ];
  }

  @override
  void dispose() {
    _hover?.cancel();
    _autoScroll?.cancel();
    _position.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onHover(Note note) {
    if (_heldRow != null || _selectedId == note.id) {
      return;
    }
    _hover?.cancel();
    if (_selectedId == null) {
      widget.viewModel.selectNote(note.id);
    } else {
      // Đi qua các thẻ khác trên đường tới AppBar không được đổi mục tiêu.
      _hover = Timer(const Duration(milliseconds: 180), () {
        widget.viewModel.selectNote(note.id);
      });
    }
  }

  // Chỉ đo các hàng đã dựng vì thẻ có ảnh và nhãn có chiều cao khác nhau.
  ({int index, Rect bounds})? _rowAt(double y) {
    final list =
        _sliverKey.currentContext?.findRenderObject()
            as RenderSliverMultiBoxAdaptor?;
    if (list == null || list.geometry == null) return null;
    final viewport = context.findRenderObject() as RenderBox;
    for (var box = list.firstChild; box != null; box = list.childAfter(box)) {
      final bounds =
          box.localToGlobal(Offset.zero, ancestor: viewport) & box.size;
      if (y <= bounds.bottom || box == list.lastChild) {
        return (index: list.indexOf(box), bounds: bounds);
      }
    }
    return null;
  }

  void _start(LongPressStartDetails details) {
    _hover?.cancel();
    final hit = _rowAt(details.localPosition.dy);
    if (hit == null || !hit.bounds.contains(details.localPosition)) return;
    final note = _rows[hit.index].note;
    if (note == null) return;
    if (widget.allowMove) {
      _cardSize = Size(hit.bounds.width, hit.bounds.height - AppSpacing.lg);
      _grab = details.localPosition - hit.bounds.topLeft;
      if (_grab.dy >= _cardSize.height) return;
      _position.value = details.localPosition;
      setState(() => _heldRow = hit.index);
    }
    widget.viewModel.selectNote(note.id);
  }

  void _move(LongPressMoveUpdateDetails details) {
    if (_heldRow == null ||
        (_pointer == null &&
            details.offsetFromOrigin.distance < AppSpacing.md)) {
      return;
    }
    final size = context.size!;
    _pointer = details.localPosition;
    _position.value = details.localPosition;
    if (!_compact && _pointer!.dx >= size.width - kMinInteractiveDimension) {
      final hit = _rowAt(_pointer!.dy);
      final offset =
          AppInsets.listWithFab.top +
          ((hit?.index ?? _heldRow!) + 0.5) * kMinInteractiveDimension -
          _pointer!.dy;
      final max =
          _rows.length * kMinInteractiveDimension +
          AppInsets.listWithFab.vertical -
          size.height;
      _scroll.jumpTo(offset.clamp(0.0, max < 0 ? 0.0 : max));
      setState(() {
        _slot = null;
        _compact = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateSlot());
    } else {
      _updateSlot();
    }
    _autoScroll ??= Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => _scrollAtEdge(),
    );
  }

  void _scrollAtEdge() {
    if (!_scroll.hasClients || _pointer == null) return;
    final y = _pointer!.dy;
    final height = context.size!.height;
    const edge = kMinInteractiveDimension;
    final delta = y < edge
        ? y - edge
        : y > height - edge
        ? y - height + edge
        : 0.0;
    final target = (_scroll.offset + delta.clamp(-edge, edge) / 5).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    if (target == _scroll.offset) return;
    _scroll.jumpTo(target);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateSlot());
  }

  void _updateSlot() {
    if (!mounted || _pointer == null) return;
    final hit = _rowAt(_pointer!.dy.clamp(0.0, context.size!.height));
    if (hit == null) return;
    final row = _rows[hit.index];
    final source = _rows[_heldRow!];
    final after = row.note == null || _pointer!.dy >= hit.bounds.center.dy;
    var index = row.index + (after && row.note != null ? 1 : 0);
    if (source.pinned == row.pinned && source.index < index) index--;
    final next = (
      pinned: row.pinned,
      index: index,
      y: (after ? hit.bounds.bottom : hit.bounds.top) - AppSpacing.sm,
    );
    if (next != _slot) setState(() => _slot = next);
  }

  void _resetDrag() {
    _autoScroll?.cancel();
    _autoScroll = null;
    _heldRow = null;
    _pointer = null;
    _slot = null;
    _compact = false;
  }

  Future<void> _end() async {
    final source = _heldRow;
    final slot = _slot;
    setState(_resetDrag);
    if (source == null || slot == null || !widget.allowMove) return;
    final vm = widget.viewModel;
    final note = _rows[source].note!;
    vm.clearSelection();
    try {
      await vm.moveNote(note.id, pinned: slot.pinned, index: slot.index);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể lưu vị trí ghi chú.')),
      );
    }
  }

  String _label(Note note) {
    if (note.title.trim().isNotEmpty) return note.title;
    return LineSplitter.split(note.content)
            .where((line) => line.trim().isNotEmpty)
            .firstOrNull ??
        'Ghi chú không tiêu đề';
  }

  Widget _row(BuildContext context, int i) {
    final row = _rows[i];
    final note = row.note;
    final selected = note != null && _selectedId == note.id;
    final primary = context.colorScheme.primary;
    final Widget child;
    if (row.pinned && _emptyPinned) {
      if (_heldRow == null) return const SizedBox.shrink();
      child = Row(
        children: [
          Icon(Icons.push_pin_outlined, size: AppIconSize.sm, color: primary),
          const SizedBox(width: AppSpacing.sm),
          Text(
            'Thả để ghim',
            style: context.textTheme.titleSmall?.copyWith(color: primary),
          ),
        ],
      );
    } else if (note == null) {
      child = Align(
        alignment: Alignment.centerLeft,
        child: Text(
          row.pinned ? 'Ghim' : 'Khác',
          style: context.textTheme.titleSmall?.copyWith(
            color: _slot?.pinned == row.pinned
                ? primary
                : context.semanticColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    } else if (_compact) {
      child = Card(
        color: AppColors.noteSchemeOf(note.backgroundColor)?.base,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _label(note),
              style: context.textTheme.bodyMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      );
    } else {
      child = MouseRegion(
        onHover: (_) => _onHover(note),
        onExit: (_) => _hover?.cancel(),
        child: widget.cardBuilder(context, note, selected),
      );
    }
    return Column(
      key: ValueKey(note?.id ?? row.pinned),
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_compact)
          Expanded(
            child: Opacity(opacity: i == _heldRow ? 0.4 : 1, child: child),
          )
        else
          Opacity(opacity: i == _heldRow ? 0.4 : 1, child: child),
        SizedBox(
          height: AppSpacing.lg,
          child: _compact
              ? Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    width: AppSpacing.xl,
                    height: AppSpacing.xxs,
                    color: context.semanticColors.textMuted,
                  ),
                )
              : null,
        ),
      ],
    );
  }

  Widget _feedback(Note note, Size viewport) {
    final scale = _compact ? 0.55 : 0.9;
    return ValueListenableBuilder<Offset>(
      valueListenable: _position,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.topLeft,
            child: Material(
              key: const ValueKey('note-drag-feedback'),
              elevation: 6,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              color: context.colorScheme.surface,
              child: widget.feedbackBuilder(note),
            ),
          ),
        ),
      ),
      builder: (context, position, child) {
        // Giữ điểm nắm trên thẻ khi đổi tỉ lệ, chỉ dịch thẻ khi chạm mép.
        final origin = position - _grab * scale;
        final maxX = viewport.width - _cardSize.width * scale;
        final maxY = viewport.height - _cardSize.height * scale;
        return Positioned(
          left: origin.dx.clamp(0.0, maxX < 0 ? 0.0 : maxX),
          top: origin.dy.clamp(0.0, maxY < 0 ? 0.0 : maxY),
          width: _cardSize.width,
          child: child!,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final slot = _slot;
    final primary = context.colorScheme.primary;
    final vm = widget.viewModel;
    final list = CustomScrollView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: AppInsets.listWithFab,
          sliver: _compact
              ? SliverFixedExtentList.builder(
                  key: _sliverKey,
                  itemExtent: kMinInteractiveDimension,
                  itemCount: _rows.length,
                  itemBuilder: _row,
                )
              : SliverList.builder(
                  key: _sliverKey,
                  itemCount: _rows.length,
                  itemBuilder: _row,
                ),
        ),
      ],
    );
    return PopScope(
      canPop: _selectedId == null,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) vm.clearSelection();
      },
      child: GestureDetector(
        onLongPressStart: _start,
        onLongPressMoveUpdate: _move,
        onLongPressEnd: (_) => _end(),
        onLongPressCancel: () {
          if (_heldRow != null) setState(_resetDrag);
        },
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            fit: StackFit.expand,
            children: [
              ScrollConfiguration(
                behavior: ScrollConfiguration.of(context)
                    .copyWith(scrollbars: false),
                child: Scrollbar(
                  controller: _scroll,
                  thumbVisibility: _pointer != null,
                  child: list,
                ),
              ),
              if (_pointer != null && !_compact)
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: AppSpacing.md,
                  child: ColoredBox(color: primary.withValues(alpha: 0.12)),
                ),
              if (_heldRow != null)
                _feedback(_rows[_heldRow!].note!, constraints.biggest),
              if (slot != null)
                Positioned(
                  top: slot.y - AppSpacing.xxs,
                  left: AppSpacing.xl,
                  right: AppSpacing.md,
                  child: Container(
                    key: const ValueKey('note-drop-slot'),
                    height: AppSpacing.xs,
                    color: primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
