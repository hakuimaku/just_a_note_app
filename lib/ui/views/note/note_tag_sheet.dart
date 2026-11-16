import 'package:flutter/material.dart' hide Theme;
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';

class NoteTagSheet extends StatefulWidget {
  const NoteTagSheet({
    super.key,
    required this.tagViewModel,
    this.initialSelectedTags = const [],
  });

  final List<Tag> initialSelectedTags;
  final TagViewModel tagViewModel;

  @override
  State<NoteTagSheet> createState() => _NoteTagSheetState();
}

class _NoteTagSheetState extends State<NoteTagSheet> {
  late List<Tag> _selectedTags;
  final TextEditingController _searchController = TextEditingController();

  static const int _maxTags = 3;

  @override
  void initState() {
    super.initState();
    _selectedTags = List.of(widget.initialSelectedTags);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, _selectedTags);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text("Nhãn (${_selectedTags.length}/$_maxTags)"),
          actions: [
            IconButton(
              onPressed: () {
                return Navigator.pop(context, _selectedTags);
              },
              icon: Icon(Icons.check),
            ),
          ],
        ),
      ),
    );
  }
}
