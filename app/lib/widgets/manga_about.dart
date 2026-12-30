import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';
import '../models/content.dart';
import '../services/library_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_text.dart';
import 'app_icon.dart';
import 'category_dialogs.dart';
import 'load_error.dart';

const _shortLines = 6;

class MangaAbout extends StatelessWidget {
  const MangaAbout({
    required this.details,
    required this.sourceName,
    required this.chapterCount,
    required this.entry,
    required this.library,
    required this.error,
    required this.onRetry,
    super.key,
  });

  final MangaDetails? details;
  final String sourceName;
  final int? chapterCount;
  // Null when the manga is not in the library, where categories belong.
  final LibraryEntry? entry;
  final LibraryService library;
  final Object? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final details = this.details;
    final entry = this.entry;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (details != null && details.description.isNotEmpty) _Description(text: details.description),
        if ((error, onRetry) case (final error?, final onRetry?))
          LoadError(error: error, onRetry: onRetry, showArt: false),
        ..._buildFacts(details),
        if (entry != null) _Categories(entry: entry, library: library),
      ],
    );
  }

  List<Widget> _buildFacts(MangaDetails? details) => [
    if (details?.status.label case final status?) _Fact(label: 'Status', value: status),
    _Fact(label: 'Source', value: sourceName),
    if (chapterCount case final count?) _Fact(label: 'Chapters', value: '$count'),
    if (details != null && details.genres.isNotEmpty)
      _Fact(label: 'Genres', value: details.genres.join(', ')),
  ];
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(color: AppColors.well, borderRadius: BorderRadius.circular(28)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Text(label, style: AppText.body.copyWith(color: AppColors.textSoft)),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppText.row.copyWith(color: AppColors.text),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Description extends StatefulWidget {
  const _Description({required this.text});

  final String text;

  @override
  State<_Description> createState() => _DescriptionState();
}

class _DescriptionState extends State<_Description> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.text,
          maxLines: _isExpanded ? null : _shortLines,
          overflow: _isExpanded ? null : TextOverflow.ellipsis,
          style: AppText.body.copyWith(color: AppColors.textSoft),
        ),
        if (widget.text.length > 240)
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => setState(() => _isExpanded = !_isExpanded),
            child: Text(_isExpanded ? 'Show less' : 'Show more'),
          ),
      ],
    ),
  );
}

class _Categories extends StatefulWidget {
  const _Categories({required this.entry, required this.library});

  final LibraryEntry entry;
  final LibraryService library;

  @override
  State<_Categories> createState() => _CategoriesState();
}

class _CategoriesState extends State<_Categories> {
  late final _all = widget.library.watchCategories();

  Future<void> _save(Set<String> categories) =>
      widget.library.setCategories(widget.entry.info, categories.toList()..sort());

  Future<void> _add(String name, List<String> known) {
    final existing = known.where((option) => option.toLowerCase() == name.toLowerCase()).firstOrNull;

    return _save({...widget.entry.categories, existing ?? name});
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _all,
    builder: (context, snapshot) {
      final known = snapshot.data ?? widget.entry.categories;
      final selected = widget.entry.categories.toSet();

      return Padding(
        padding: const EdgeInsets.fromLTRB(2, 14, 2, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 8),
              child: Text('Categories', style: AppText.chip.copyWith(color: AppColors.textSoft)),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in known)
                  FilterChip(
                    label: Text(name),
                    showCheckmark: false,
                    selected: selected.contains(name),
                    onSelected: (isSelected) =>
                        _save(isSelected ? {...selected, name} : selected.difference({name})),
                  ),
                ActionChip(
                  avatar: const AppIcon(AppIcons.add, size: 18, color: AppColors.textSoft),
                  label: const Text('New'),
                  onPressed: () => showNewCategory(context, onCreate: (name) => _add(name, known)),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
