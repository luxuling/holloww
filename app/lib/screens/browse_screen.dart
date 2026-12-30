import 'package:material_ui/material_ui.dart';

import '../models/content.dart';
import '../services/content_service.dart';
import '../services/library_service.dart';
import '../utils/loaders.dart';
import '../widgets/load_error.dart';
import '../widgets/manga_grid.dart';
import '../widgets/pattern_art.dart';
import '../widgets/search_field.dart';
import '../widgets/section_page.dart';
import '../widgets/site_select.dart';
import '../widgets/sort_menu.dart';

typedef OpenManga = void Function(MangaInfo manga);

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({required this.content, required this.onOpen, super.key});

  final ContentService content;
  final OpenManga onOpen;

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  late final _sources = Loader(widget.content.getSources);

  @override
  void dispose() {
    _sources.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SectionPage(
    background: HeaderPattern(
      Pattern.squares,
      width: 265,
      top: -48,
      right: -36,
      opacity: 0.3,
      fadeStart: isWideLayout(context) ? 10 : 110,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Browse'),
        Expanded(
          child: ListenableBuilder(
            listenable: _sources,
            builder: (context, _) => switch ((_sources.value, _sources.error)) {
              (final sources?, _) when sources.isNotEmpty => _SourceBrowser(
                content: widget.content,
                sources: sources,
                onOpen: widget.onOpen,
              ),
              (_, final error?) => LoadError(error: error, onRetry: _sources.load),
              _ => const LoadingGrid(),
            },
          ),
        ),
      ],
    ),
  );
}

class _SourceBrowser extends StatefulWidget {
  const _SourceBrowser({required this.content, required this.sources, required this.onOpen});

  final ContentService content;
  final List<Source> sources;
  final OpenManga onOpen;

  @override
  State<_SourceBrowser> createState() => _SourceBrowserState();
}

class _SourceBrowserState extends State<_SourceBrowser> {
  // Keeps the typed text when the window changes between its two layouts.
  final _searchKey = GlobalKey();
  late Source _source = widget.sources.first;
  late PagedLoader<MangaSummary> _results = _createLoader();
  MangaSort _sort = MangaSort.popular;
  String _query = '';

  PagedLoader<MangaSummary> _createLoader() {
    final (source, sort, query) = (_source, _sort, _query);

    return PagedLoader(
      keyOf: (manga) => manga.key,
      read: (page) async {
        final result = query.isEmpty
            ? await widget.content.list(source.id, sort, page)
            : await widget.content.search(source.id, query, page);

        return (items: result.items, hasNextPage: result.hasNextPage);
      },
    );
  }

  void _change({Source? source, MangaSort? sort, String? query}) {
    final previous = _results;

    setState(() {
      _source = source ?? _source;
      _sort = sort ?? _sort;
      _query = query ?? _query;
      _results = _createLoader();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
  }

  @override
  void dispose() {
    _results.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, isWideLayout(context) ? 24 : 20),
        child: isWideLayout(context) ? _buildWideControls() : _buildControls(),
      ),
      Expanded(
        child: MangaGrid(
          key: ObjectKey(_results),
          loader: _results,
          onOpen: (manga) => widget.onOpen((
            sourceId: _source.id,
            mangaKey: manga.key,
            title: manga.title,
            coverUrl: manga.coverUrl,
          )),
        ),
      ),
    ],
  );

  Widget _buildWideControls() => Row(
    spacing: 16,
    children: [
      _buildSiteSelect(),
      Expanded(child: _buildSearch(height: 44)),
      if (_query.isEmpty) _buildSort(),
    ],
  );

  Widget _buildControls() => Column(
    spacing: 14,
    children: [
      _buildSearch(height: 52),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: _buildSiteSelect()),
          if (_query.isEmpty) _buildSort(),
        ],
      ),
    ],
  );

  Widget _buildSearch({required double height}) => SearchField(
    key: _searchKey,
    hint: 'Search ${_source.name}',
    height: height,
    delay: const Duration(milliseconds: 400),
    onChanged: (query) => _change(query: query),
  );

  Widget _buildSiteSelect() => SiteSelect(
    sources: widget.sources,
    selected: _source,
    onSelected: (source) {
      if (source != _source) _change(source: source);
    },
  );

  Widget _buildSort() => SortMenu(
    value: _sort,
    options: MangaSort.values,
    labelOf: (sort) => sort.label,
    onChanged: (sort) => _change(sort: sort),
  );
}
