import 'package:flutter/widgets.dart';

import 'reader_view.dart';

class ZoomArea extends StatefulWidget {
  const ZoomArea({required this.onZoomed, required this.onTapUp, required this.child, super.key});

  final ValueChanged<bool> onZoomed;
  final GestureTapUpCallback onTapUp;
  final Widget child;

  @override
  State<ZoomArea> createState() => ZoomAreaState();
}

class ZoomAreaState extends State<ZoomArea> {
  double _scale = minZoom;
  Offset _offset = Offset.zero;
  double _startScale = minZoom;
  Size _size = Size.zero;

  void zoomBy(double factor) => _zoomTo(_scale * factor, _size.center(Offset.zero));

  void _zoomTo(double scale, Offset focal) {
    final next = scale.clamp(minZoom, maxZoom);
    final fromCenter = focal - _size.center(Offset.zero);
    final wasZoomed = _scale > minZoom;

    setState(() {
      _offset = _limit(fromCenter - (fromCenter - _offset) * (next / _scale), next);
      _scale = next;
    });
    if (wasZoomed != next > minZoom) widget.onZoomed(next > minZoom);
  }

  Offset _limit(Offset offset, double scale) {
    final max = _size * ((scale - 1) / 2);

    return Offset(offset.dx.clamp(-max.width, max.width), offset.dy.clamp(-max.height, max.height));
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_scale > minZoom) setState(() => _offset = _limit(_offset + details.focalPointDelta, _scale));
    if (details.pointerCount > 1) _zoomTo(_startScale * details.scale, details.localFocalPoint);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      _size = constraints.biggest;

      return ReaderGestures(
        onScaleStart: (_) => _startScale = _scale,
        onScaleUpdate: _onScaleUpdate,
        onTapUp: widget.onTapUp,
        child: ClipRect(
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..translateByDouble(_offset.dx, _offset.dy, 0, 1)
              ..scaleByDouble(_scale, _scale, 1, 1),
            child: widget.child,
          ),
        ),
      );
    },
  );
}
