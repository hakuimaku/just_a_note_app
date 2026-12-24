import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/add_tag_dialog.dart';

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
          title: TextField(
            controller: _searchController,
            autocorrect: false,
            enableSuggestions: false,
            textAlignVertical: TextAlignVertical.center,
            style: context.textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: 'Tìm nhãn (${_selectedTags.length}/$_maxTags)...',
              filled: false,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              suffixIcon: ListenableBuilder(
                listenable: _searchController,
                builder: (context, _) {
                  if (_searchController.text.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return IconButton(
                    icon: const Icon(Icons.close, size: AppIconSize.md),
                    onPressed: () => _searchController.clear(),
                  );
                },
              ),
            ),
          ),
          actions: [
            IconButton(
              onPressed: () => Navigator.pop(context, _selectedTags),
              icon: const Icon(Icons.check),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () async {
            final result = await AddTagDialog.show(
              context,
              existingNames: widget.tagViewModel.tags
                  .map((t) => t.name)
                  .toList(),
            );
            if (!mounted || result == null) return;

            await widget.tagViewModel.addTag(result.name, color: result.color);
          },
          child: const Icon(Icons.add),
        ),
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
          child: Material(
            type: MaterialType.transparency,
            child: ListenableBuilder(
              listenable: Listenable.merge([
                widget.tagViewModel,
                _searchController,
              ]),
              builder: (context, child) {
                final tags = widget.tagViewModel.tags;
                if (tags.isEmpty) {
                  return Center(
                    child: Text(
                      'Chưa có nhãn nào',
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: context.semanticColors.textSecondary,
                      ),
                    ),
                  );
                }

                final query = _searchController.text.trim().toLowerCase();
                final filteredTags = query.isEmpty
                    ? tags
                    : tags
                          .where((t) => t.name.toLowerCase().contains(query))
                          .toList();

                if (filteredTags.isEmpty) {
                  return Center(
                    child: Text(
                      'Không tìm thấy nhãn phù hợp',
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: context.semanticColors.textSecondary,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: AppInsets.listWithFab,
                  itemCount: filteredTags.length,
                  itemBuilder: (context, index) {
                    final tag = filteredTags[index];
                    final isSelected = _selectedTags.any((t) => t.id == tag.id);

                    return CheckboxListTile(
                      value: isSelected,
                      secondary: Icon(Icons.label, color: tag.color),
                      title: Text(tag.name),
                      onChanged: (checked) {
                        if (checked == true &&
                            _selectedTags.length >= _maxTags) {
                          ScaffoldMessenger.of(context)
                            ..clearSnackBars()
                            ..showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Chỉ được chọn tối đa $_maxTags nhãn',
                                ),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          return;
                        }

                        setState(() {
                          if (checked == true) {
                            _selectedTags.add(tag);
                          } else {
                            _selectedTags.removeWhere((t) => t.id == tag.id);
                          }
                        });
                      },
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
