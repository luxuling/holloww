import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'reader_page.dart';
import 'reader_view.dart';
import 'zoom_area.dart';

class PagedView extends ReaderView {
  const PagedView({
    required super.urls,
    required super.images,
    required super.initialPage,
    required super.onPage,
    required super.onSeen,
    required super.onToggleControls,
    required super.end,
    required super.placeholder,
    required this.rightToLeft,
    super.key,
  });

  final bool rightToLeft;

  @override
  ReaderViewState<PagedView> createState() => _PagedViewState();
}

class _PagedViewState extends ReaderViewState<PagedView> {
  static const _turn = Duration(milliseconds: 200);
  // A wheel sends many events for one push, which must turn only one page.
  static const _wheelPause = Duration(milliseconds: 250);

  late final _pages = PageController(initialPage: widget.initialPage);
  late int _current = widget.initialPage;
  final _zoomAreas = <int, GlobalKey<ZoomAreaState>>{};
  final _sinceWheel = Stopwatch()..start();
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.onSeen(_current));
  }

  // Someone waiting after the last page is on the first page of the next chapter once it arrives.
  @override
  void didUpdateWidget(PagedView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasPastEnd = _current >= oldWidget.urls.length;
    if (wasPastEnd && _current < widget.urls.length) _reportAfterFrame();
  }

  void _reportAfterFrame() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _report();
  });

  void _report() {
    if (_current >= widget.urls.length) return;

    widget.onPage(_current);
    widget.onSeen(_current);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  void showPage(int page) => _pages.jumpToPage(page);

  @override
  bool move({required bool forward, required bool wholePage}) {
    final next = _current + (forward ? 1 : -1);
    if (next < 0 || next > widget.urls.length) return false;

    MediaQuery.disableAnimationsOf(context)
        ? _pages.jumpToPage(next)
        : _pages.animateToPage(next, duration: _turn, curve: Curves.easeOut);

    return true;
  }

  @override
  void zoomBy(double factor) => _zoomAreas[_current]?.currentState?.zoomBy(factor);

  void _onPageChanged(int page) {
    setState(() {
      _current = page;
      _zoomed = false;
    });
    _report();
  }

  void _onTapUp(TapUpDetails details) {
    final position = details.localPosition.dx / context.size!.width;
    if (_zoomed || (position > 1 / 3 && position < 2 / 3)) return widget.onToggleControls();

    move(forward: (position > 0.5) != widget.rightToLeft, wholePage: true);
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;

    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final down = event.scrollDelta.dy > 0;
      if (isZoomKeyPressed()) return zoomBy(down ? 1 / zoomStep : zoomStep);
      if (_sinceWheel.elapsed < _wheelPause) return;

      _sinceWheel.reset();
      move(forward: down, wholePage: true);
    });
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerSignal: _onPointerSignal,
    child: PageView.builder(
      controller: _pages,
      reverse: widget.rightToLeft,
      allowImplicitScrolling: true,
      physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
      onPageChanged: _onPageChanged,
      itemCount: widget.urls.length + 1,
      itemBuilder: (context, index) {
        if (index == widget.urls.length) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onToggleControls,
            child: Center(child: widget.end),
          );
        }

        return ZoomArea(
          key: _zoomAreas.putIfAbsent(index, GlobalKey.new),
          onZoomed: (zoomed) => setState(() => _zoomed = zoomed),
          onTapUp: _onTapUp,
          child: Center(
            child: ReaderPage(
              image: widget.images.provide(widget.urls[index]),
              number: index + 1,
              // Twice the screen keeps a zoomed page sharp. Smaller images stay at their own size.
              width: MediaQuery.sizeOf(context).width * 2,
              fit: BoxFit.contain,
              placeholder: widget.placeholder,
            ),
          ),
        );
      },
    ),
  );
}
