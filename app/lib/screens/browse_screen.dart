import 'package:material_ui/material_ui.dart';

import '../models/content.dart';
import '../services/content_service.dart';
import '../services/library_service.dart';
import '../utils/loaders.dart';
import '../widgets/load_error.dart';
import '../widgets/manga_grid.dart';
import '../widgets/search_field.dart';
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
    children: [
      SearchField(
        hint: 'Search ${_source.name}',
        delay: const Duration(milliseconds: 400),
        onChanged: (query) => _change(query: query),
      ),
      Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
            SortMenu(
              value: _sort,
              options: MangaSort.values,
              labelOf: (sort) => sort.label,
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
