import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../services/cover_art.dart';

class AsciiCover extends StatefulWidget {
  const AsciiCover({required this.url, required this.width, super.key});

  final String? url;
  final double width;

  @override
  State<AsciiCover> createState() => _AsciiCoverState();
}

class _AsciiCoverState extends State<AsciiCover> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(AsciiCover old) {
    super.didUpdateWidget(old);
    if (old.url == widget.url) return;

    _show(null);
    unawaited(_load());
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final url = widget.url;
    if (url == null) return;

    final image = await CoverArt.instance.load(url);
    if (!mounted || url != widget.url) {
      image?.dispose();
      return;
    }
    setState(() => _show(image));
  }

  void _show(ui.Image? image) {
    _image?.dispose();
    _image = image;
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedOpacity(
      opacity: _image == null ? 0 : 1,
      duration: const Duration(milliseconds: 200),
      child: RawImage(
        image: _image,
        width: widget.width,
        height: widget.width / artAspectRatio,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.medium,
      ),
    ),
  );
}
