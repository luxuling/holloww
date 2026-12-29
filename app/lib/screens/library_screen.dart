import 'package:material_ui/material_ui.dart';

import '../models/library_filter.dart';
import '../services/library_service.dart';
import '../widgets/category_dialogs.dart';
import '../widgets/cover_grid.dart';
import '../widgets/message_view.dart';
import '../widgets/search_field.dart';
import '../widgets/sort_menu.dart';
import '../widgets/stream_view.dart';
import 'browse_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({required this.library, required this.onOpen, super.key});

  final LibraryService library;
  final OpenManga onOpen;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  String? _category;
  bool _favoritesOnly = false;
  LibrarySort _sort = LibrarySort.title;

  void _show({String? category, bool favoritesOnly = false}) => setState(() {
    _category = category;
    _favoritesOnly = favoritesOnly;
  });

  @override
  Widget build(BuildContext context) => StreamView(
    watch: widget.library.watchLibrary,
    empty: const MessageView(
      icon: Icons.collections_bookmark_outlined,
      title: 'Your library is empty',
      message: 'Find something to read in Browse and add it here.',
    ),
    builder: (context, items) {
      final categories = sortCategories([for (final item in items) item.entry]);
      // A category disappears when its last manga leaves it.
      final category = categories.contains(_category) ? _category : null;
      final shown = LibraryFilter(
        query: _query,
        category: category,
        favoritesOnly: _favoritesOnly,
        sort: _sort,
      ).apply(items);

      return Column(
        children: [
          SearchField(hint: 'Search your library', onChanged: (query) => setState(() => _query = query)),
          _buildFilters(categories, category),
          Expanded(child: shown.isEmpty ? _buildNoMatches() : _buildGrid(shown)),
        ],
      );
    },
  );

  Widget _buildFilters(List<String> categories, String? category) => Row(
    children: [
      Expanded(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(12),
          child: Row(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All'),
                showCheckmark: false,
                selected: category == null && !_favoritesOnly,
                onSelected: (_) => _show(),
              ),
              ChoiceChip(
                label: const Text('Favorites'),
                showCheckmark: false,
                selected: _favoritesOnly,
                onSelected: (_) => _show(favoritesOnly: true),
              ),
              for (final name in categories)
                ChoiceChip(
                  label: Text(name),
                  showCheckmark: false,
                  selected: name == category,
                  onSelected: (_) => _show(category: name),
                ),
            ],
          ),
        ),
      ),
      if (category != null) _buildCategoryMenu(category),
      SortMenu(
        value: _sort,
        options: LibrarySort.values,
        labelOf: (sort) => sort.label,
        onChanged: (sort) => setState(() => _sort = sort),
      ),
    ],
  );

  Widget _buildCategoryMenu(String category) => PopupMenuButton<VoidCallback>(
    tooltip: 'Options for $category',
    onSelected: (action) => action(),
    itemBuilder: (_) => [
      PopupMenuItem(
        value: () => showRenameCategory(
          context,
          library: widget.library,
          name: category,
          onRenamed: (name) => _show(category: name),
        ),
        child: const Text('Rename category'),
      ),
      PopupMenuItem(
        value: () => showDeleteCategory(context, library: widget.library, name: category),
        child: const Text('Delete category'),
      ),
    ],
  );

  Widget _buildNoMatches() => MessageView(
    icon: Icons.search_off,
    title: 'Nothing here',
    message: _query.isEmpty
        ? 'Open a manga and tap the star to make it a favorite.'
        : 'No title in this list matches "$_query".',
  );

  Widget _buildGrid(List<LibraryItem> items) => LayoutBuilder(
    builder: (context, constraints) => CustomScrollView(
      slivers: [
        CoverGrid(
          width: constraints.maxWidth,
          itemCount: items.length,
          itemBuilder: (index) {
            final entry = items[index].entry;

            return (
              title: entry.title,
              coverUrl: entry.coverUrl,
              badge: entry.favorite ? const _FavoriteBadge() : null,
              onTap: () => widget.onOpen(entry.info),
            );
          },
        ),
      ],
    ),
  );
}

class _FavoriteBadge extends StatelessWidget {
  const _FavoriteBadge();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(color: colors.surface, shape: BoxShape.circle),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(Icons.star, size: 16, color: colors.primary, semanticLabel: 'Favorite'),
      ),
    );
  }
}
