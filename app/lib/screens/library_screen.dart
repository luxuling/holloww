import 'package:material_ui/material_ui.dart';

import '../models/library_filter.dart';
import '../services/library_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../utils/format.dart';
import '../widgets/app_logo.dart';
import '../widgets/app_menu.dart';
import '../widgets/category_dialogs.dart';
import '../widgets/continue_card.dart';
import '../widgets/cover_grid.dart';
import '../widgets/empty_state.dart';
import '../widgets/message_view.dart';
import '../widgets/pattern_art.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/search_field.dart';
import '../widgets/section_page.dart';
import '../widgets/sliver_folder.dart';
import '../widgets/sort_menu.dart';
import '../widgets/stream_view.dart';
import 'browse_screen.dart';
import 'library_search_screen.dart';

const _tileRatio = 108 / 140;

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    required this.library,
    required this.onOpen,
    required this.onContinue,
    required this.onBrowse,
    super.key,
  });

  final LibraryService library;
  final OpenManga onOpen;
  final OpenManga onContinue;
  final VoidCallback onBrowse;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  String? _category;
  bool _favoritesOnly = false;
  bool _isSearching = false;
  LibrarySort _sort = LibrarySort.title;

  void _openSearch() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => LibrarySearchScreen(library: widget.library, onOpen: widget.onOpen),
    ),
  );

  void _closeSearch() => setState(() {
    _query = '';
    _isSearching = false;
  });

  @override
  Widget build(BuildContext context) => StreamView(
    watch: () => widget.library.watchHistory(limit: 1),
    builder: (context, history) => StreamView(
      watch: widget.library.watchLibrary,
      builder: (context, items) => items.isEmpty && history.isEmpty
          ? _buildEmpty(context)
          : _buildPage(context, items, history.firstOrNull),
    ),
  );

  Widget _buildEmpty(BuildContext context) => SectionPage(
    child: Stack(
      children: [
        Padding(
          padding: EdgeInsets.only(top: isWideLayout(context) ? 0 : 20),
          child: EmptyState(
            pattern: Pattern.grid,
            artWidth: 361,
            artHeight: 480,
            opacity: 0.6,
            title: 'Your library is empty',
            message: 'Find something to read in Browse and add it here.',
            action: FilledButton(onPressed: widget.onBrowse, child: const Text('Open Browse')),
          ),
        ),
        if (!isWideLayout(context)) const Positioned(top: 21, left: 20, child: AppLogo()),
      ],
    ),
  );

  Widget _buildPage(BuildContext context, List<LibraryItem> items, HistoryItem? last) {
    final isWide = isWideLayout(context);
    final categories = sortCategories([for (final item in items) item.entry]);
    // A category disappears when its last manga leaves it.
    final category = categories.contains(_category) ? _category : null;
    final shown = LibraryFilter(
      query: isWide ? _query : '',
      category: category,
      favoritesOnly: _favoritesOnly,
      sort: _sort,
    ).apply(items);

    return SectionPage(
      background: isWide
          ? null
          : const HeaderPattern(Pattern.grid, width: 313, top: -180, right: -84, opacity: 0.34),
      child: CustomScrollView(
        slivers: [
          if (!isWide) SliverToBoxAdapter(child: _buildHeader()),
          if (last != null)
            SliverToBoxAdapter(
              child: ContinueCard(item: last, onContinue: () => widget.onContinue(last.manga)),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverFolder(
              labels: ('Library', 'Favorites'),
              selected: _favoritesOnly ? 1 : 0,
              onSelected: (index) => setState(() => _favoritesOnly = index == 1),
              slivers: [
                SliverToBoxAdapter(child: _buildFilters(categories, category, isWide: isWide)),
                if (shown.isEmpty)
                  SliverToBoxAdapter(child: _buildNoMatches(items, isWide: isWide))
                else
                  _buildGrid(shown, isWide: isWide),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
    child: Row(
      children: [
        const AppLogo(),
        const Spacer(),
        RoundIconButton(icon: AppIcons.search, tooltip: 'Search your library', onPressed: _openSearch),
      ],
    ),
  );

  Widget _buildFilters(List<String> categories, String? category, {required bool isWide}) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 16, 16, 18),
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 16),
            child: Row(
              spacing: 8,
              children: [
                _buildChip('All', isSelected: category == null, onSelected: () => _show(null)),
                for (final name in categories)
                  ContextMenu(
                    entries: [
                      (
                        'Rename category',
                        () => showRenameCategory(
                          context,
                          library: widget.library,
                          name: name,
                          onRenamed: _show,
                        ),
                      ),
                      (
                        'Delete category',
                        () => showDeleteCategory(context, library: widget.library, name: name),
                      ),
                    ],
                    child: _buildChip(name, isSelected: name == category, onSelected: () => _show(name)),
                  ),
              ],
            ),
          ),
        ),
        if (isWide && _isSearching)
          SizedBox(
            width: 322,
            child: SearchField.open(
              hint: 'Search your library',
              height: 44,
              onChanged: (query) => setState(() => _query = query),
              onClose: _closeSearch,
            ),
          )
        else if (isWide)
          RoundIconButton(
            icon: AppIcons.search,
            tooltip: 'Search your library',
            color: AppColors.well,
            size: 44,
            onPressed: () => setState(() => _isSearching = true),
          ),
        SortMenu(
          value: _sort,
          options: LibrarySort.values,
          labelOf: (sort) => sort.label,
          onChanged: (sort) => setState(() => _sort = sort),
          isCompact: true,
        ),
      ],
    ),
  );

  void _show(String? category) => setState(() => _category = category);

  Widget _buildChip(String label, {required bool isSelected, required VoidCallback onSelected}) => ChoiceChip(
    label: Text(label),
    showCheckmark: false,
    selected: isSelected,
    onSelected: (_) => onSelected(),
  );

  Widget _buildNoMatches(List<LibraryItem> items, {required bool isWide}) {
    final (title, message) = switch (items) {
      [] => ('Your library is empty', 'Find something to read in Browse and add it here.'),
      _ when isWide && _query.isNotEmpty => ('Nothing here', 'No title in this list matches "$_query".'),
      _ => ('Nothing here', 'Open a manga and tap the star to make it a favorite.'),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: MessageView(title: title, message: message),
    );
  }

  Widget _buildGrid(List<LibraryItem> items, {required bool isWide}) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    sliver: LibraryGrid(
      items: items,
      onOpen: widget.onOpen,
      spacing: isWide ? 9 : 12,
      background: AppColors.card,
    ),
  );
}

class LibraryGrid extends StatelessWidget {
  const LibraryGrid({
    required this.items,
    required this.onOpen,
    required this.spacing,
    required this.background,
    super.key,
  });

  final List<LibraryItem> items;
  final OpenManga onOpen;
  final double spacing;
  final Color background;

  @override
  Widget build(BuildContext context) => CoverGrid(
    spacing: spacing,
    aspectRatio: isWideLayout(context) ? 156 / 220 : _tileRatio,
    background: background,
    itemCount: items.length,
    itemBuilder: (index) {
      final (:entry, lastReadAt: _, :lastChapter) = items[index];

      return (
        title: entry.title,
        coverUrl: entry.coverUrl,
        tag: lastChapter == null ? null : 'Ch. ${formatChapterNumber(lastChapter)}',
        onTap: () => onOpen(entry.info),
      );
    },
  );
}
