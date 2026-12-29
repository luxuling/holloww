import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';
import '../models/content.dart';
import '../services/content_service.dart';
import '../services/library_service.dart';
import '../utils/loaders.dart';
import '../utils/resume.dart';
import '../widgets/category_dialogs.dart';
import '../widgets/cover_image.dart';
import '../widgets/load_error.dart';
import 'reader_screen.dart';

const _maxContentWidth = 840.0;

class MangaScreen extends StatefulWidget {
  const MangaScreen({required this.manga, required this.content, required this.library, super.key});

  final MangaInfo manga;
  final ContentService content;
  final LibraryService library;

  @override
  State<MangaScreen> createState() => _MangaScreenState();
}

class _MangaScreenState extends State<MangaScreen> {
  late final _details = Loader(_readDetails);
  late final _chapters = Loader(
    () => widget.content.getChapters(widget.manga.sourceId, widget.manga.mangaKey),
  );
  late final _progress = widget.library.watchProgress(widget.manga);
  late final _entry = widget.library.watchEntry(widget.manga);

  MangaInfo get _manga => (
    sourceId: widget.manga.sourceId,
    mangaKey: widget.manga.mangaKey,
    title: _details.value?.title ?? widget.manga.title,
    coverUrl: _details.value?.coverUrl ?? widget.manga.coverUrl,
  );

  Future<MangaDetails> _readDetails() async {
    final details = await widget.content.getDetails(widget.manga.sourceId, widget.manga.mangaKey);
    await widget.library.updateInfo((
      sourceId: widget.manga.sourceId,
      mangaKey: widget.manga.mangaKey,
      title: details.title,
      coverUrl: details.coverUrl ?? widget.manga.coverUrl,
    ));

    return details;
  }

  void _read(List<Chapter> chapters, int index) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ReaderScreen(
        manga: _manga,
        chapters: chapters,
        initialIndex: index,
        content: widget.content,
        library: widget.library,
      ),
    ),
  );

  Future<void> _mark(List<Chapter> chapters, {required bool read}) => widget.library.markChapters(_manga, [
    for (final chapter in chapters) (key: chapter.key, name: chapter.name, number: chapter.number),
  ], read: read);

  @override
  void dispose() {
    _details.dispose();
    _chapters.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: StreamBuilder(
      stream: _progress,
      builder: (context, progress) => ListenableBuilder(
        listenable: Listenable.merge([_details, _chapters]),
        builder: (context, _) => LayoutBuilder(
          builder: (context, constraints) {
            final side = ((constraints.maxWidth - _maxContentWidth) / 2).clamp(0.0, double.infinity);

            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: side + 16),
                  sliver: SliverToBoxAdapter(child: _buildHeader(progress.data)),
                ),
                SliverPadding(
                  padding: EdgeInsets.only(left: side, right: side, bottom: 24),
                  sliver: _buildChapters(progress.data ?? const {}),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _buildHeader(Map<String, ChapterProgress>? progress) {
    final text = Theme.of(context).textTheme;
    final details = _details.value;
    final facts = [?details?.status.label, ...?details?.genres];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CoverImage(url: _manga.coverUrl, width: 112),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(header: true, child: Text(_manga.title, style: text.titleLarge)),
                  if (facts.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(facts.join(', '), style: text.bodyMedium),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        StreamBuilder(
          stream: _entry,
          builder: (context, snapshot) => Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ?_buildReadButton(progress),
              ..._buildLibraryButtons(
                snapshot.data,
                isKnown: snapshot.connectionState == ConnectionState.active,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (details != null && details.description.isNotEmpty) _Description(text: details.description),
      ],
    );
  }

  Widget? _buildReadButton(Map<String, ChapterProgress>? progress) {
    final chapters = _chapters.value;
    if (chapters == null || progress == null) return null;

    final index = findResumeIndex(chapters, progress);
    if (index == null) return null;

    return FilledButton.icon(
      onPressed: () => _read(chapters, index),
      icon: const Icon(Icons.play_arrow),
      label: Text(progress.isEmpty ? 'Start reading' : 'Continue ${chapters[index].name}'),
    );
  }

  List<Widget> _buildLibraryButtons(LibraryEntry? entry, {required bool isKnown}) {
    if (entry == null) {
      return [
        OutlinedButton.icon(
          onPressed: isKnown ? () => widget.library.addToLibrary(_manga) : null,
          icon: const Icon(Icons.bookmark_add_outlined),
          label: const Text('Add to library'),
        ),
      ];
    }

    return [
      OutlinedButton.icon(
        onPressed: () => widget.library.removeFromLibrary(_manga),
        icon: const Icon(Icons.bookmark_added),
        label: const Text('In library'),
      ),
      IconButton(
        tooltip: entry.favorite ? 'Remove from favorites' : 'Add to favorites',
        isSelected: entry.favorite,
        onPressed: () => widget.library.setFavorite(_manga, favorite: !entry.favorite),
        icon: const Icon(Icons.star_border),
        selectedIcon: const Icon(Icons.star),
      ),
      IconButton(
        tooltip: 'Categories',
        onPressed: () => showCategoryPicker(context, library: widget.library, entry: entry),
        icon: const Icon(Icons.label_outline),
      ),
    ];
  }

  Widget _buildChapters(Map<String, ChapterProgress> progress) {
    final chapters = _chapters.value;
    if (chapters == null) {
      final error = _chapters.error;

      return SliverToBoxAdapter(
        child: error == null
            ? const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            : LoadError(error: error, onRetry: _retry),
      );
    }

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Semantics(
              header: true,
              child: Text(switch (chapters.length) {
                0 => 'No chapters yet',
                1 => '1 chapter',
                final count => '$count chapters',
              }, style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
        ),
        SliverList.builder(
          itemCount: chapters.length,
          itemBuilder: (context, index) => _ChapterTile(
            chapter: chapters[index],
            onOpen: () => _read(chapters, index),
            progress: progress[chapters[index].key],
            onMark: (read) => _mark([chapters[index]], read: read),
            onMarkEarlier: () => _mark(chapters.sublist(index), read: true),
          ),
        ),
      ],
    );
  }

  void _retry() {
    _chapters.load();
    if (_details.value == null) _details.load();
  }
}

class _Description extends StatefulWidget {
  const _Description({required this.text});

  final String text;

  @override
  State<_Description> createState() => _DescriptionState();
}

class _DescriptionState extends State<_Description> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        widget.text,
        maxLines: _expanded ? null : 4,
        overflow: _expanded ? null : TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      if (widget.text.length > 160)
        TextButton(
          onPressed: () => setState(() => _expanded = !_expanded),
          child: Text(_expanded ? 'Show less' : 'Show more'),
        ),
    ],
  );
}

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({
    required this.chapter,
    required this.progress,
    required this.onOpen,
    required this.onMark,
    required this.onMarkEarlier,
  });

  final Chapter chapter;
  final ChapterProgress? progress;
  final VoidCallback onOpen;
  final ValueChanged<bool> onMark;
  final VoidCallback onMarkEarlier;

  @override
  Widget build(BuildContext context) {
    final isRead = progress?.read ?? false;
    final lastPage = progress?.lastPage ?? 0;
    final date = chapter.publishedAt;
    final colors = Theme.of(context).colorScheme;
    final facts = [
      if (isRead) 'Read' else if (lastPage > 0) 'Page ${lastPage + 1}',
      if (date != null) MaterialLocalizations.of(context).formatShortDate(date),
    ];

    return ListTile(
      onTap: onOpen,
      title: Text(chapter.name),
      subtitle: facts.isEmpty ? null : Text(facts.join(', ')),
      textColor: isRead ? colors.onSurfaceVariant : null,
      trailing: PopupMenuButton<VoidCallback>(
        tooltip: 'Options for ${chapter.name}',
        onSelected: (action) => action(),
        itemBuilder: (context) => [
          PopupMenuItem(
            value: () => onMark(!isRead),
            child: Text(isRead ? 'Mark as unread' : 'Mark as read'),
          ),
          PopupMenuItem(value: onMarkEarlier, child: const Text('Mark this and earlier as read')),
        ],
      ),
    );
  }
}
