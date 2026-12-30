import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../pattern_art.dart';

const _errorBackground = Color(0xFF0F0F0F);

class ReaderPage extends StatefulWidget {
  const ReaderPage({
    required this.image,
    required this.number,
    required this.width,
    required this.fit,
    required this.placeholder,
    this.onAspectRatio,
    super.key,
  });

  final ImageProvider image;
  final int number;
  final double width;
  final BoxFit fit;
  final Widget placeholder;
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
      // Not loadingBuilder, which says nothing until the first bytes have arrived.
      frameBuilder: (context, child, frame, _) =>
          frame == null ? SizedBox.expand(child: widget.placeholder) : child,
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
  Widget build(BuildContext context) => SizedBox.expand(
    child: ColoredBox(
      color: _errorBackground,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            children: [
              const PatternArt(Pattern.star, width: 238, opacity: 0.35),
              const SizedBox(height: 31),
              Text("Page $number didn't load", style: AppText.title.copyWith(color: AppColors.white)),
              const SizedBox(height: 18),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 168),
                child: FilledButton(onPressed: onRetry, child: const Text('Try again')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
