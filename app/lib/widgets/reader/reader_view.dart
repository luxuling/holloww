import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../services/page_images.dart';

const minZoom = 1.0;
const maxZoom = 4.0;
const zoomStep = 1.25;

abstract class ReaderView extends StatefulWidget {
  const ReaderView({
    required this.urls,
    required this.images,
    required this.initialPage,
    required this.onPage,
    required this.onSeen,
    required this.onToggleControls,
    required this.end,
    required this.placeholder,
    super.key,
  });

  // Grows at the end as following chapters load.
  final List<String> urls;
  final PageImages images;
  final int initialPage;
  final ValueChanged<int> onPage;
  // Called with the last page whose end has been on screen.
  final ValueChanged<int> onSeen;
  final VoidCallback onToggleControls;
  // Shown after the last page while nothing follows it.
  final Widget end;
  // Shown in place of a page that is still loading.
  final Widget placeholder;
}

abstract class ReaderViewState<T extends ReaderView> extends State<T> {
  void showPage(int page);

  // Returns false when there is nothing further in that direction.
  bool move({required bool forward, required bool wholePage});

  void zoomBy(double factor);
}

// Takes over as soon as a second finger lands. The usual recognizer waits for movement and loses to scrolling.
class PinchRecognizer extends ScaleGestureRecognizer {
  int _pointers = 0;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    if (++_pointers == 2) resolve(GestureDisposition.accepted);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _pointers = 0;
    super.didStopTrackingLastPointer(pointer);
  }
}

class ReaderGestures extends StatelessWidget {
  const ReaderGestures({
    required this.onScaleStart,
    required this.onScaleUpdate,
    required this.onTapUp,
    required this.child,
    super.key,
  });

  final GestureScaleStartCallback onScaleStart;
  final GestureScaleUpdateCallback onScaleUpdate;
  final GestureTapUpCallback onTapUp;
  final Widget child;

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    gestures: {
      PinchRecognizer: GestureRecognizerFactoryWithHandlers<PinchRecognizer>(
        PinchRecognizer.new,
        (recognizer) => recognizer
          ..onStart = onScaleStart
          ..onUpdate = onScaleUpdate,
      ),
      TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
        TapGestureRecognizer.new,
        (recognizer) => recognizer.onTapUp = onTapUp,
      ),
    },
    child: child,
  );
}

bool isZoomKeyPressed() => HardwareKeyboard.instance.isControlPressed;
