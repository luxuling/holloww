import 'package:flutter/widgets.dart';

import '../theme/app_icons.dart';

const _grid = 24.0;
const _strokeWidth = 1.5;

class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {this.size, this.color, this.semanticLabel, super.key});

  final List<IconPath> icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final picture = CustomPaint(
      size: Size.square(size ?? theme.size!),
      painter: _IconPainter(icon, color ?? theme.color!),
    );

    return semanticLabel == null
        ? ExcludeSemantics(child: picture)
        : Semantics(label: semanticLabel, image: true, child: picture);
  }
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.icon, this.color);

  static final _paths = <String, Path>{};

  final List<IconPath> icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _grid);

    for (final (path, :filled) in icon) {
      canvas.drawPath(
        _paths.putIfAbsent(path, () => parsePath(path)),
        Paint()
          ..color = color
          ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeWidth = _strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.icon != icon || old.color != color;
}

// Knows only the absolute commands M, L, C and Z, with a space between all parts.
Path parsePath(String data) {
  final path = Path();
  final parts = data.split(' ').iterator;
  double next() => double.parse((parts..moveNext()).current);

  while (parts.moveNext()) {
    switch (parts.current) {
      case 'M':
        path.moveTo(next(), next());
      case 'L':
        path.lineTo(next(), next());
      case 'C':
        path.cubicTo(next(), next(), next(), next(), next(), next());
      case 'Z':
        path.close();
      case final part:
        throw FormatException('unknown path command', part);
    }
  }

  return path;
}
