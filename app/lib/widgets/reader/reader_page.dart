import 'package:material_ui/material_ui.dart';

class ReaderPage extends StatefulWidget {
  const ReaderPage({
    required this.image,
    required this.number,
    required this.width,
    required this.fit,
    this.onAspectRatio,
    super.key,
  });

  final ImageProvider image;
  final int number;
  final double width;
  final BoxFit fit;
  final ValueChanged<double>? onAspectRatio;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  int _attempt = 0;
  bool _reported = false;

  late final _provider = ResizeImage(
    widget.image,
    width: (widget.width * MediaQuery.devicePixelRatioOf(context)).round(),
    policy: ResizeImagePolicy.fit,
  );

  Future<void> _retry() async {
    await _provider.evict();
    await widget.image.evict();
    if (mounted) setState(() => _attempt++);
  }

  void _report(ImageInfo info) {
    if (_reported) return;

    _reported = true;
    final ratio = info.image.width / info.image.height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onAspectRatio?.call(ratio);
    });
  }

  @override
  Widget build(BuildContext context) => _ImageSize(
    key: ValueKey(_attempt),
    provider: _provider,
    onImage: _report,
    child: Image(
      image: _provider,
      fit: widget.fit,
      width: widget.fit == BoxFit.fill ? double.infinity : null,
      height: widget.fit == BoxFit.fill ? double.infinity : null,
      semanticLabel: 'Page ${widget.number}',
      gaplessPlayback: true,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : const Center(child: CircularProgressIndicator()),
      errorBuilder: (context, error, _) => _PageError(number: widget.number, onRetry: _retry),
    ),
  );
}

class _ImageSize extends StatefulWidget {
  const _ImageSize({required this.provider, required this.onImage, required this.child, super.key});

  final ImageProvider provider;
  final ValueChanged<ImageInfo> onImage;
  final Widget child;

  @override
  State<_ImageSize> createState() => _ImageSizeState();
}

class _ImageSizeState extends State<_ImageSize> {
  ImageStream? _stream;
  late final _listener = ImageStreamListener((info, _) {
    widget.onImage(info);
    info.dispose();
  }, onError: (_, _) {});

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stream != null) return;

    _stream = widget.provider.resolve(createLocalImageConfiguration(context))..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _PageError extends StatelessWidget {
  const _PageError({required this.number, required this.onRetry});

  final int number;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text("Page $number didn't load", style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          FilledButton.tonal(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}
