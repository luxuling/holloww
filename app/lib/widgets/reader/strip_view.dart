import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'reader_page.dart';
import 'reader_view.dart';

const _maxPageWidth = 800.0;

class StripView extends ReaderView {
  const StripView({
    required super.urls,
    required super.images,
    required super.initialPage,
    required super.onPage,
    required super.onSeen,
    required super.onToggleControls,
    required super.end,
    required super.placeholder,
    super.key,
  });

  @override
  ReaderViewState<StripView> createState() => _StripViewState();
}

class _StripViewState extends ReaderViewState<StripView> {
  // Used until a page has loaded. Like every real page, it follows the width.
  static const _expectedRatio = 2 / 3;
  static const _glide = Duration(milliseconds: 150);

  final _scroll = ScrollController();
  // Heights are known only once images load. Kept here, so pages scrolled away return at the same size.
  final _ratios = <int, double>{};
  // Pages before the anchor grow upwards, so their loading never moves what is on screen.
  Key _anchorKey = UniqueKey();
  late int _anchor = widget.initialPage;
  late int _current = widget.initialPage;
  double _scale = minZoom;
  double _startScale = minZoom;
  double _shift = 0;
  Size _view = Size.zero;

  double get _pageWidth => min(_view.width, _maxPageWidth) * _scale;

  double _heightOf(int page) => _pageWidth / (_ratios[page] ?? _expectedRatio);

  // Scroll offsets start at the anchor page, and earlier pages have negative ones.
  double _offsetOf(int page) {
    var offset = 0.0;
    for (var i = _anchor; i < page; i++) {
      offset += _heightOf(i);
    }
    for (var i = page; i < _anchor; i++) {
      offset -= _heightOf(i);
    }

    return offset;
  }

  @override
  void didUpdateWidget(StripView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.urls.length != widget.urls.length) _trackAfterFrame();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void showPage(int page) {
    setState(() {
      _anchor = page;
      _anchorKey = UniqueKey();
      _current = page;
    });
    _scroll.jumpTo(0);
    widget.onPage(page);
  }

  @override
  bool move({required bool forward, required bool wholePage}) {
    final position = _scroll.position;
    final distance = position.viewportDimension * (wholePage ? 0.85 : 0.25);
    final target = (position.pixels + (forward ? distance : -distance)).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < 1) return false;

    MediaQuery.disableAnimationsOf(context)
        ? _scroll.jumpTo(target)
        : _scroll.animateTo(target, duration: _glide, curve: Curves.easeOut);

    return true;
  }

  @override
  void zoomBy(double factor) => _zoomTo(_scale * factor, _view.center(Offset.zero));

  // Every height follows the page width, so scaling the scroll offset keeps the same spot under the fingers.
  void _zoomTo(double scale, Offset focal) {
    final next = scale.clamp(minZoom, maxZoom);
    final change = next / _scale;
    if (change == 1) return;

    final fromCenter = focal.dx - _view.width / 2;
    final position = _scroll.position;
    position.correctPixels((position.pixels + focal.dy) * change - focal.dy);

    setState(() {
      _scale = next;
      _shift = _limit(fromCenter - (fromCenter - _shift) * change);
    });
  }

  // Turning the phone changes every height, so the offset has to follow.
  void _resize(Size view) {
    final previousWidth = _pageWidth;
    _view = view;
    if (previousWidth == 0 || previousWidth == _pageWidth || !_scroll.hasClients) return;

    _scroll.position.correctPixels(_scroll.position.pixels * _pageWidth / previousWidth);
    _shift = _limit(_shift);
  }

  double _limit(double shift) {
    final max = ((_pageWidth - _view.width) / 2).clamp(0.0, double.infinity);

    return shift.clamp(-max, max);
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_scale > minZoom) setState(() => _shift = _limit(_shift + details.focalPointDelta.dx));
    if (details.pointerCount > 1) _zoomTo(_startScale * details.scale, details.localFocalPoint);
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || !isZoomKeyPressed()) return;

    GestureBinding.instance.pointerSignalResolver.register(
      event,
      (_) => zoomBy(event.scrollDelta.dy > 0 ? 1 / zoomStep : zoomStep),
    );
  }

  void _trackAfterFrame() => WidgetsBinding.instance.addPostFrameCallback((_) => _track());

  void _track() {
    if (!mounted || !_scroll.hasClients) return;

    final top = _scroll.position.pixels;
    final middle = top + _view.height / 2;
    final bottom = top + _view.height + 1;
    var current = widget.urls.length - 1;
    int? seen;
    var end = _offsetOf(0);

    for (var page = 0; page < widget.urls.length; page++) {
      end += _heightOf(page);
      if (end <= bottom && _ratios.containsKey(page)) seen = page;
      if (end > middle && page < current) current = page;
      if (end > bottom) break;
    }

    if (current != _current) {
      _current = current;
      widget.onPage(current);
    }
    if (seen != null) widget.onSeen(seen);
  }

  // A page that loads out of sight must not push away what is being read.
  void _setRatio(int page, double ratio) {
    final start = _offsetOf(page);
    final previousHeight = _heightOf(page);
    setState(() => _ratios[page] = ratio);

    final growth = _heightOf(page) - previousHeight;
    final position = _scroll.position;
    if (page >= _anchor && start < position.pixels) position.correctBy(growth);
    if (page < _anchor && start > position.pixels + _view.height / 2) position.correctBy(-growth);

    _trackAfterFrame();
  }

  Widget _buildPage(int page) => Listener(
    onPointerSignal: _onPointerSignal,
    child: ClipRect(
      child: OverflowBox(
        minWidth: _pageWidth,
        maxWidth: _pageWidth,
        child: Transform.translate(
          offset: Offset(_shift, 0),
          child: ReaderPage(
            key: ValueKey(page),
            image: widget.images.provide(widget.urls[page]),
            number: page + 1,
            width: min(_view.width, _maxPageWidth),
            fit: BoxFit.fill,
            placeholder: widget.placeholder,
            onAspectRatio: (ratio) => _setRatio(page, ratio),
          ),
        ),
      ),
    ),
  );

  Widget _buildPages({required int count, required int Function(int index) pageAt, Key? key}) =>
      SliverVariedExtentList.builder(
        key: key,
        itemCount: count,
        itemExtentBuilder: (index, _) => index < count ? _heightOf(pageAt(index)) : null,
        itemBuilder: (_, index) => _buildPage(pageAt(index)),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      _resize(constraints.biggest);

      return ReaderGestures(
        onScaleStart: (_) => _startScale = _scale,
        onScaleUpdate: _onScaleUpdate,
        onTapUp: (_) => widget.onToggleControls(),
        child: NotificationListener<ScrollNotification>(
          onNotification: (_) {
            _track();
            return false;
          },
          child: CustomScrollView(
            controller: _scroll,
            center: _anchorKey,
            scrollCacheExtent: const ScrollCacheExtent.viewport(1),
            slivers: [
              _buildPages(count: _anchor, pageAt: (index) => _anchor - 1 - index),
              _buildPages(
                key: _anchorKey,
                count: widget.urls.length - _anchor,
                pageAt: (index) => _anchor + index,
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: _view.height * 0.6,
                  child: Center(child: widget.end),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
