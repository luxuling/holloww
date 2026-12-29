import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/content.dart';
import '../services/content_service.dart';
import '../services/library_service.dart';
import '../utils/loaders.dart';
import '../widgets/load_error.dart';
import '../widgets/manga_grid.dart';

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
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _sources,
    builder: (context, _) => switch ((_sources.value, _sources.error)) {
      (final sources?, _) when sources.isNotEmpty => _SourceBrowser(
        content: widget.content,
        sources: sources,
        onOpen: widget.onOpen,
      ),
      (_, final error?) => LoadError(error: error, onRetry: _sources.load),
      _ => const Center(child: CircularProgressIndicator()),
    },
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
  static const _searchDelay = Duration(milliseconds: 400);

  final _search = TextEditingController();
  late Source _source = widget.sources.first;
  late PagedLoader<MangaSummary> _results = _createLoader();
  MangaSort _sort = MangaSort.popular;
  String _query = '';
  Timer? _searchTimer;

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

  void _applySearch() {
    _searchTimer?.cancel();
    final query = _search.text.trim();
    if (query != _query) _change(query: query);
  }

  void _onSearchChanged(String text) {
    _searchTimer?.cancel();
    text.isEmpty ? _applySearch() : _searchTimer = Timer(_searchDelay, _applySearch);
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _search.dispose();
    _results.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onChanged: _onSearchChanged,
          onSubmitted: (_) => _applySearch(),
          maxLength: 100,
          decoration: InputDecoration(
            hintText: 'Search ${_source.name}',
            counterText: '',
            prefixIcon: const Icon(Icons.search),
            border: const OutlineInputBorder(),
            suffixIcon: ListenableBuilder(
              listenable: _search,
              builder: (context, _) => _search.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _search.clear();
                        _applySearch();
                      },
                    ),
            ),
          ),
        ),
      ),
      Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(12),
              child: Row(
                spacing: 8,
                children: [
                  for (final source in widget.sources)
                    ChoiceChip(
                      label: Text(source.name),
                      showCheckmark: false,
                      selected: source == _source,
                      onSelected: (_) => source == _source ? null : _change(source: source),
                    ),
                ],
              ),
            ),
          ),
          if (_query.isEmpty)
            _SortMenu(
              sort: _sort,
              onChanged: (sort) => _change(sort: sort),
            ),
        ],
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
}

class _SortMenu extends StatelessWidget {
  const _SortMenu({required this.sort, required this.onChanged});

  final MangaSort sort;
  final ValueChanged<MangaSort> onChanged;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final option in MangaSort.values)
        MenuItemButton(
          onPressed: option == sort ? () {} : () => onChanged(option),
          trailingIcon: option == sort ? const Icon(Icons.check, semanticLabel: 'Selected') : null,
          child: Text(option.label),
        ),
    ],
    builder: (context, menu, _) => Tooltip(
      message: 'Sort',
      child: TextButton.icon(
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        icon: const Icon(Icons.swap_vert),
        label: Text(sort.label),
      ),
    ),
  );
}
