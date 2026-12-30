import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/content.dart';
import '../models/reader_mode.dart';
import '../services/content_service.dart';
import '../services/library_service.dart';
import '../services/page_images.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../utils/loaders.dart';
import '../widgets/app_icon.dart';
import '../widgets/load_error.dart';
import '../widgets/reader/paged_view.dart';
import '../widgets/reader/reader_view.dart';
import '../widgets/reader/strip_view.dart';

const _preloadedPages = 3;
// How close to the end the next chapter starts loading.
const _pagesAhead = 4;

typedef _FirstChapter = ({List<String> urls, int startPage, ReaderMode mode});

// A chapter's place in the row of pages that the reader shows as one.
typedef _OpenChapter = ({int index, int start, int pageCount});

class ReaderScreen extends StatefulWidget {
  ReaderScreen({
    required this.manga,
    required this.chapters,
    required this.initialIndex,
    required this.content,
    required this.library,
    PageImages? images,
    super.key,
  }) : images = images ?? CachedPageImages.instance;

  final MangaInfo manga;
  // Newest first, as the server sends them.
  final List<Chapter> chapters;
  final int initialIndex;
  final ContentService content;
  final LibraryService library;
  final PageImages images;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  static const _saveDelay = Duration(milliseconds: 500);
  static const _announceTime = Duration(seconds: 2);

  // Always dark, because pages are easier to read against black.
  static final _theme = buildTheme(background: Colors.black);

  final _focus = FocusNode();
  late final AppLifecycleListener _lifecycle;
  late Loader<_FirstChapter> _first;
  Loader<List<String>>? _next;
  GlobalKey<ReaderViewState> _view = GlobalKey();
  ReaderMode? _mode;
  Timer? _saveTimer;
  Timer? _announceTimer;
  final _opened = <_OpenChapter>[];
  List<String> _urls = const [];
  final _finished = <int>{};
  late int _firstIndex = widget.initialIndex;
  int _page = 0;
  bool _unsaved = false;
  bool _controlsVisible = false;
  bool _announcing = false;

  _OpenChapter? get _current => _opened.where((open) => open.start <= _page).lastOrNull;
  int get _index => _current?.index ?? _firstIndex;
  int get _pageInChapter => _page - (_current?.start ?? 0);
  Chapter get _chapter => widget.chapters[_index];
  bool get _hasNext => _index > 0;
  bool get _hasPrevious => _index < widget.chapters.length - 1;

  @override
  void initState() {
    super.initState();
    _first = _loadFirst(_firstIndex);
    _lifecycle = AppLifecycleListener(onInactive: _saveNow, onHide: _saveNow);
    _updateSystemBars();
  }

  @override
  void dispose() {
    _saveNow();
    _lifecycle.dispose();
    _announceTimer?.cancel();
    _first.dispose();
    _next?.dispose();
    _focus.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<List<String>> _getUrls(int index) =>
      widget.content.getPageUrls(widget.manga.sourceId, widget.manga.mangaKey, widget.chapters[index].key);

  Loader<_FirstChapter> _loadFirst(int index) => Loader(() async {
    final urls = await _getUrls(index);
    final progress = await widget.library.getProgress(widget.manga, widget.chapters[index].key);
    final mode = _mode ?? await widget.library.getReaderMode(widget.manga) ?? ReaderMode.strip;
    final startPage = progress == null || progress.read ? 0 : min(progress.lastPage, urls.length - 1);

    if (mounted && index == _firstIndex && _opened.isEmpty) {
      _mode = mode;
      _append(index, urls);
      _onPage(startPage);
    }

    return (urls: urls, startPage: startPage, mode: mode);
  });

  void _append(int index, List<String> urls) {
    _opened.add((index: index, start: _urls.length, pageCount: urls.length));
    _urls = [..._urls, ...urls];
  }

  void _loadNextIfNear() {
    final last = _opened.last;
    if (last.index == 0 || _next != null || _page < _urls.length - _pagesAhead) return;

    final index = last.index - 1;
    late final Loader<List<String>> loader;
    loader = Loader(() => _getUrls(index))
      ..addListener(() {
        final urls = loader.value;
        if (!mounted || loader != _next) return;

        setState(() {
          if (urls == null) return;

          _append(index, urls);
          _next = null;
        });
        if (urls == null) return;

        WidgetsBinding.instance.addPostFrameCallback((_) => loader.dispose());
        unawaited(_preload());
        _loadNextIfNear();
      });
    _next = loader;
  }

  void _openChapter(int index) {
    if (index < 0 || index >= widget.chapters.length) return;

    _saveNow();
    final loaded = _opened.where((open) => open.index == index).firstOrNull;
    if (loaded != null) return _view.currentState?.showPage(loaded.start);

    final (first, next) = (_first, _next);
    setState(() {
      _firstIndex = index;
      _opened.clear();
      _urls = const [];
      _finished.clear();
      _page = 0;
      _next = null;
      _view = GlobalKey();
      _first = _loadFirst(index);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      first.dispose();
      next?.dispose();
    });
  }

  // One at a time, and only while the reader is still at the page that asked for it.
  Future<void> _preload() async {
    final page = _page;

    for (final url in _urls.skip(page + 1).take(_preloadedPages)) {
      if (!mounted || page != _page) return;

      await widget.images.preload(url);
    }
  }

  void _onPage(int page) {
    final previousIndex = _index;
    if (_opened.first.start <= page && _isOtherChapter(page)) _saveNow();

    setState(() => _page = page);
    if (_index != previousIndex) _announce();
    _scheduleSave();
    unawaited(_preload());
    _loadNextIfNear();
  }

  bool _isOtherChapter(int page) {
    final open = _current;

    return open != null && (page < open.start || page >= open.start + open.pageCount);
  }

  void _onSeen(int page) {
    for (final open in _opened) {
      if (open.start + open.pageCount - 1 > page || !_finished.add(open.index)) continue;

      open.index == _index
          ? _scheduleSave()
          : unawaited(_save(open.index, page: open.pageCount - 1, read: true));
    }
  }

  void _announce() {
    _announceTimer?.cancel();
    _announcing = true;
    _announceTimer = Timer(_announceTime, () => setState(() => _announcing = false));
  }

  void _scheduleSave() {
    _unsaved = true;
    // Not restarted, or turning pages quickly would postpone saving until the reader pauses.
    if (_saveTimer?.isActive ?? false) return;

    _saveTimer = Timer(_saveDelay, _saveNow);
  }

  void _saveNow() {
    _saveTimer?.cancel();
    if (!_unsaved) return;

    _unsaved = false;
    unawaited(_save(_index, page: _pageInChapter, read: _finished.contains(_index)));
  }

  Future<void> _save(int index, {required int page, required bool read}) {
    final chapter = widget.chapters[index];

    return widget.library.saveProgress(
      widget.manga,
      (key: chapter.key, name: chapter.name, number: chapter.number),
      page: page,
      read: read,
    );
  }

  Future<void> _setMode(ReaderMode mode) async {
    setState(() {
      _mode = mode;
      _view = GlobalKey();
    });
    await widget.library.setReaderMode(widget.manga, mode);
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    _updateSystemBars();
  }

  void _updateSystemBars() => SystemChrome.setEnabledSystemUIMode(
    _controlsVisible ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky,
  );

  void _move({required bool forward, bool wholePage = true}) =>
      _view.currentState?.move(forward: forward, wholePage: wholePage);

  void _showPageInChapter(int page) => _view.currentState?.showPage((_current?.start ?? 0) + page);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;

    final shift = HardwareKeyboard.instance.isShiftPressed;
    final rightIsForward = _mode != ReaderMode.rightToLeft;
    final inStrip = _mode == ReaderMode.strip;

    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _move(forward: true, wholePage: !inStrip);
      case LogicalKeyboardKey.arrowUp:
        _move(forward: false, wholePage: !inStrip);
      case LogicalKeyboardKey.arrowRight:
        _move(forward: rightIsForward);
      case LogicalKeyboardKey.arrowLeft:
        _move(forward: !rightIsForward);
      case LogicalKeyboardKey.space:
        _move(forward: !shift);
      case LogicalKeyboardKey.pageDown:
        _move(forward: true);
      case LogicalKeyboardKey.pageUp:
        _move(forward: false);
      case LogicalKeyboardKey.home:
        _showPageInChapter(0);
      case LogicalKeyboardKey.end:
        if (_current case final open?) _showPageInChapter(open.pageCount - 1);
      case LogicalKeyboardKey.equal || LogicalKeyboardKey.add || LogicalKeyboardKey.numpadAdd:
        _view.currentState?.zoomBy(zoomStep);
      case LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract:
        _view.currentState?.zoomBy(1 / zoomStep);
      case LogicalKeyboardKey.keyN when event is KeyDownEvent:
        _openChapter(_index - 1);
      case LogicalKeyboardKey.keyP when event is KeyDownEvent:
        _openChapter(_index + 1);
      case LogicalKeyboardKey.enter when event is KeyDownEvent:
        _toggleControls();
      case LogicalKeyboardKey.escape when event is KeyDownEvent:
        Navigator.of(context).maybePop();
      default:
        return KeyEventResult.ignored;
    }

    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: _theme,
    child: Scaffold(
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: ListenableBuilder(
          listenable: _first,
          builder: (context, _) {
            final open = _current;

            return Stack(
              children: [
                Positioned.fill(child: open == null ? _buildLoading() : _buildView()),
                if (_controlsVisible || open == null)
                  _buildTopBar()
                else
                  _ChapterName(name: _chapter.name, visible: _announcing),
                if (_controlsVisible && open != null) _buildBottomBar(open.pageCount),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _buildLoading() => switch (_first.error) {
    final error? => LoadError(error: error, onRetry: _first.load),
    null => const Center(child: CircularProgressIndicator()),
  };

  Widget _buildView() {
    final end = _ReaderEnd(isNewest: _opened.last.index == 0, next: _next);

    return _mode == ReaderMode.strip
        ? StripView(
            key: _view,
            urls: _urls,
            images: widget.images,
            initialPage: _page,
            onPage: _onPage,
            onSeen: _onSeen,
            onToggleControls: _toggleControls,
            end: end,
          )
        : PagedView(
            key: _view,
            urls: _urls,
            images: widget.images,
            initialPage: _page,
            onPage: _onPage,
            onSeen: _onSeen,
            onToggleControls: _toggleControls,
            end: end,
            rightToLeft: _mode == ReaderMode.rightToLeft,
          );
  }

  Widget _buildTopBar() => Positioned(
    top: 0,
    left: 0,
    right: 0,
    child: AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_chapter.name, style: _theme.textTheme.titleMedium),
          Text(widget.manga.title, overflow: TextOverflow.ellipsis, style: _theme.textTheme.bodySmall),
        ],
      ),
      actions: [
        PopupMenuButton<ReaderMode>(
          tooltip: 'Reading mode',
          icon: const AppIcon(AppIcons.swapVertical),
          initialValue: _mode,
          onSelected: _setMode,
          itemBuilder: (_) => [
            for (final mode in ReaderMode.values)
              CheckedPopupMenuItem(value: mode, checked: mode == _mode, child: Text(mode.label)),
          ],
        ),
      ],
    ),
  );

  Widget _buildBottomBar(int pageCount) => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    child: Material(
      color: _theme.colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Previous chapter',
              onPressed: _hasPrevious ? () => _openChapter(_index + 1) : null,
              icon: const AppIcon(AppIcons.previous),
            ),
            Expanded(
              child: _PageSlider(
                page: _pageInChapter,
                pageCount: pageCount,
                rightToLeft: _mode == ReaderMode.rightToLeft,
                onChanged: (page) {
                  _showPageInChapter(page);
                  _focus.requestFocus();
                },
              ),
            ),
            Text('${_pageInChapter + 1} / $pageCount'),
            IconButton(
              tooltip: 'Next chapter',
              onPressed: _hasNext ? () => _openChapter(_index - 1) : null,
              icon: const AppIcon(AppIcons.next),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PageSlider extends StatefulWidget {
  const _PageSlider({
    required this.page,
    required this.pageCount,
    required this.rightToLeft,
    required this.onChanged,
  });

  final int page;
  final int pageCount;
  final bool rightToLeft;
  final ValueChanged<int> onChanged;

  @override
  State<_PageSlider> createState() => _PageSliderState();
}

class _PageSliderState extends State<_PageSlider> {
  double? _dragged;

  @override
  Widget build(BuildContext context) {
    final last = widget.pageCount - 1;
    if (last == 0) return const SizedBox.shrink();

    final value = _dragged ?? widget.page.toDouble();

    return Directionality(
      textDirection: widget.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
      child: Slider(
        value: value,
        max: last.toDouble(),
        divisions: last,
        label: '${value.round() + 1}',
        semanticFormatterCallback: (value) => 'Page ${value.round() + 1}',
        onChanged: (value) => setState(() => _dragged = value),
        onChangeEnd: (value) {
          setState(() => _dragged = null);
          widget.onChanged(value.round());
        },
      ),
    );
  }
}

class _ChapterName extends StatelessWidget {
  const _ChapterName({required this.name, required this.visible});

  final String name;
  final bool visible;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    bottom: 32,
    child: IgnorePointer(
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: Center(
          child: Material(
            color: Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Semantics(liveRegion: visible, child: Text(name)),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ReaderEnd extends StatelessWidget {
  const _ReaderEnd({required this.isNewest, required this.next});

  final bool isNewest;
  final Loader<List<String>>? next;

  @override
  Widget build(BuildContext context) {
    final next = this.next;
    if (isNewest) return Text("You're up to date", style: Theme.of(context).textTheme.titleMedium);
    // Nothing is loading yet, and a spinner here would animate off screen.
    if (next == null) return const SizedBox.shrink();

    return switch (next.error) {
      final error? => LoadError(error: error, onRetry: next.load),
      null => const CircularProgressIndicator(),
    };
  }
}
