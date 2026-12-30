import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';
import '../models/content.dart';
import '../services/content_service.dart';
import '../services/library_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_text.dart';
import '../utils/loaders.dart';
import '../utils/resume.dart';
import '../widgets/app_icon.dart';
import '../widgets/ascii_cover.dart';
import '../widgets/chapter_row.dart';
import '../widgets/cover_image.dart';
import '../widgets/load_error.dart';
import '../widgets/manga_about.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/sliver_folder.dart';
import 'reader_screen.dart';

// Below this, the cover and the chapters do not fit beside each other.
const _splitWidth = 900.0;
const _paneWidth = 412.0;
const _solidBarOffset = 120.0;

typedef _View = ({Map<String, ChapterProgress>? progress, LibraryEntry? entry, bool isEntryKnown});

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
  late final _sources = Loader(widget.content.getSources);
  late final _chapters = Loader(
    () => widget.content.getChapters(widget.manga.sourceId, widget.manga.mangaKey),
  );
  late final _progress = widget.library.watchProgress(widget.manga);
  late final _entry = widget.library.watchEntry(widget.manga);
  final _scroll = ScrollController();
  int _tab = 0;

  MangaInfo get _manga => (
    sourceId: widget.manga.sourceId,
    mangaKey: widget.manga.mangaKey,
    title: _details.value?.title ?? widget.manga.title,
    coverUrl: _details.value?.coverUrl ?? widget.manga.coverUrl,
  );

  // The ID is the name in lower case, which has to do when the server cannot be reached.
  String get _sourceName {
    final id = widget.manga.sourceId;
    final source = _sources.value?.where((source) => source.id == id).firstOrNull;

    return source?.name ?? id.replaceFirst(id[0], id[0].toUpperCase());
  }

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

  Future<void> _toggleFavorite(LibraryEntry? entry) => entry == null
      ? widget.library.addFavorite(_manga)
      : widget.library.setFavorite(_manga, favorite: !entry.favorite);

  void _retry() {
    _chapters.load();
    if (_details.value == null) _details.load();
    if (_sources.value == null) _sources.load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _details.dispose();
    _sources.dispose();
    _chapters.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: StreamBuilder(
      stream: _progress,
      builder: (context, progress) => StreamBuilder(
        stream: _entry,
        builder: (context, entry) => ListenableBuilder(
          listenable: Listenable.merge([_details, _sources, _chapters]),
          builder: (context, _) {
            final view = (
              progress: progress.data,
              entry: entry.data,
              isEntryKnown: entry.connectionState == ConnectionState.active,
            );

            return MediaQuery.sizeOf(context).width >= _splitWidth ? _buildSplit(view) : _buildSingle(view);
          },
        ),
      ),
    ),
  );

  Widget _buildSingle(_View view) => Stack(
    children: [
      CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverToBoxAdapter(child: _buildHeader(view)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            sliver: _buildFolder(view, edge: 14),
          ),
        ],
      ),
      Positioned(top: 0, left: 0, right: 0, child: _buildTopBar(view)),
    ],
  );

  // Clear over the artwork, and solid once the chapters scroll under it.
  Widget _buildTopBar(_View view) => ListenableBuilder(
    listenable: _scroll,
    builder: (context, child) => ColoredBox(
      color: AppColors.background.withValues(
        alpha: _scroll.hasClients ? (_scroll.offset / _solidBarOffset).clamp(0, 1) : 0,
      ),
      child: child,
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          spacing: 8,
          children: [
            _buildBackButton(),
            const Spacer(),
            _buildLibraryButton(view),
            _buildFavoriteButton(view),
          ],
        ),
      ),
    ),
  );

  Widget _buildHeader(_View view) => LayoutBuilder(
    builder: (context, constraints) => Stack(
      children: [
        _Backdrop(url: _manga.coverUrl, width: constraints.maxWidth.clamp(0, 600)),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 176 + MediaQuery.paddingOf(context).top, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 18,
                children: [
                  _buildCover(width: 132, height: 170),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 64),
                          child: _buildTitle(),
                        ),
                        const SizedBox(height: 4),
                        _buildSource(),
                      ],
                    ),
                  ),
                ],
              ),
              if (_buildReadButton(view.progress) case final button?) ...[const SizedBox(height: 18), button],
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildSplit(_View view) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        width: _paneWidth,
        child: Stack(
          children: [
            _Backdrop(url: _manga.coverUrl, width: _paneWidth),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(40, 88, 12, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCover(width: 260, height: 335),
                    const SizedBox(height: 17),
                    _buildTitle(),
                    const SizedBox(height: 6),
                    _buildSource(),
                    const SizedBox(height: 18),
                    Row(
                      spacing: 8,
                      children: [
                        if (_buildReadButton(view.progress) case final button?) Expanded(child: button),
                        _buildFavoriteButton(view),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 12, 0),
                child: Row(children: [_buildBackButton(), const Spacer(), _buildLibraryButton(view)]),
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 24, 0),
            child: CustomScrollView(slivers: [_buildFolder(view, edge: 16)]),
          ),
        ),
      ),
    ],
  );

  Widget _buildBackButton() => RoundIconButton(
    icon: AppIcons.arrowLeft,
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    onPressed: () => Navigator.maybePop(context),
  );

  Widget _buildLibraryButton(_View view) {
    final isSaved = view.entry != null;

    return RoundIconButton(
      icon: isSaved ? AppIcons.bookmarkFilled : AppIcons.bookmark,
      tooltip: isSaved ? 'Remove from library' : 'Add to library',
      onPressed: switch (view) {
        (progress: _, entry: _, isEntryKnown: false) => null,
        _ when isSaved => () => widget.library.removeFromLibrary(_manga),
        _ => () => widget.library.addToLibrary(_manga),
      },
    );
  }

  Widget _buildFavoriteButton(_View view) {
    final isFavorite = view.entry?.favorite ?? false;

    return RoundIconButton(
      icon: isFavorite ? AppIcons.starFilled : AppIcons.star,
      tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
      onPressed: view.isEntryKnown ? () => _toggleFavorite(view.entry) : null,
    );
  }

  Widget _buildCover({required double width, required double height}) => TaggedCover(
    cover: CoverImage(url: _manga.coverUrl, width: width, height: height, radius: 22),
    tag: switch (_chapters.value) {
      final chapters? when chapters.isNotEmpty => '${chapters.length} ch.',
      _ => null,
    },
    background: AppColors.background,
  );

  Widget _buildTitle() => Semantics(
    header: true,
    child: Text(
      _manga.title,
      maxLines: 4,
      overflow: TextOverflow.ellipsis,
      style: AppText.display.copyWith(color: AppColors.white),
    ),
  );

  Widget _buildSource() => Text('From $_sourceName', style: AppText.body.copyWith(color: AppColors.textSoft));

  Widget? _buildReadButton(Map<String, ChapterProgress>? progress) {
    final chapters = _chapters.value;
    if (chapters == null || progress == null) return null;

    final index = findResumeIndex(chapters, progress);
    if (index == null) return null;

    return FilledButton.icon(
      style: const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(64, 56))),
      onPressed: () => _read(chapters, index),
      icon: const AppIcon(AppIcons.play, size: 20),
      label: Text(
        progress.isEmpty ? 'Start reading' : _describeResume(chapters[index], progress[chapters[index].key]),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildFolder(_View view, {required double edge}) => SliverFolder(
    labels: ('Chapters', 'About'),
    selected: _tab,
    onSelected: (tab) => setState(() => _tab = tab),
    slivers: [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(edge, 16, edge, 0),
        sliver: _tab == 0 ? _buildChapters(view.progress ?? const {}) : _buildAbout(view),
      ),
    ],
  );

  Widget _buildAbout(_View view) => SliverToBoxAdapter(
    child: MangaAbout(
      details: _details.value,
      sourceName: _sourceName,
      chapterCount: _chapters.value?.length,
      entry: view.entry,
      library: widget.library,
      onRetry: _details.error == null ? null : _retry,
      error: _details.error,
    ),
  );

  Widget _buildChapters(Map<String, ChapterProgress> progress) {
    final chapters = _chapters.value;
    if (chapters == null) {
      final error = _chapters.error;

      return SliverToBoxAdapter(
        child: error == null ? const LoadingRows() : LoadError(error: error, onRetry: _retry, showArt: false),
      );
    }
    if (chapters.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No chapters yet',
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: AppColors.textSoft),
          ),
        ),
      );
    }

    final resumeIndex = findResumeIndex(chapters, progress);
    final now = DateTime.now();

    return SliverList.separated(
      itemCount: chapters.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) => ChapterRow(
        chapter: chapters[index],
        progress: progress[chapters[index].key],
        isNext: index == resumeIndex,
        now: now,
        onOpen: () => _read(chapters, index),
        onMark: (read) => _mark([chapters[index]], read: read),
        onMarkEarlier: () => _mark(chapters.sublist(index), read: true),
      ),
    );
  }
}

String _describeResume(Chapter chapter, ChapterProgress? progress) {
  // "Chapter 32" reads better in lower case inside a sentence, but other names stay as the site writes them.
  final name = chapter.name.replaceFirst(RegExp('^Chapter '), 'chapter ');
  final page = progress == null || progress.read || progress.lastPage == 0
      ? ''
      : ', page ${progress.lastPage + 1}';

  return 'Continue $name$page';
}

class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.url, required this.width});

  final String? url;
  final double width;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      AsciiCover(url: url, width: width),
      _buildShade(top: 100, bottom: 0, colors: [_clear, AppColors.background], stops: const [0, 0.9]),
      _buildShade(top: 0, height: 100, colors: [AppColors.background.withValues(alpha: 0.95), _clear]),
    ],
  );

  static final _clear = AppColors.background.withValues(alpha: 0);

  Widget _buildShade({
    required double top,
    required List<Color> colors,
    double? bottom,
    double? height,
    List<double>? stops,
  }) => Positioned(
    top: top,
    left: 0,
    right: 0,
    bottom: bottom,
    height: height,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
          stops: stops,
        ),
      ),
    ),
  );
}
