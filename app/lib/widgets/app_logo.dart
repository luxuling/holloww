import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import 'app_icon.dart';

const _symbolGrid = 28.0;
const _symbol =
    'M 2.5 0 L 5 0 C 5 5.52 9.03 10 14 10 C 18.97 10 23 5.52 23 0 L 25.5 0 C 26.88 0 28 1.12 28 2.5 '
    'L 28 25.5 C 28 26.88 26.88 28 25.5 28 L 23 28 C 23 22.48 18.97 18 14 18 C 9.03 18 5 22.48 5 28 '
    'L 2.5 28 C 1.12 28 0 26.88 0 25.5 L 0 2.5 C 0 1.12 1.12 0 2.5 0 Z';

class AppLogo extends StatelessWidget {
  const AppLogo({this.size = _symbolGrid, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'holloww',
    image: true,
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(size: Size.square(size), painter: _SymbolPainter()),
          SizedBox(width: size * 0.35),
          Text(
            'holloww',
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: 'Figtree',
              fontSize: size * 27 / 28,
              height: 1.2,
              fontWeight: FontWeight.w700,
              letterSpacing: size * 27 / 28 * -0.03,
              color: AppColors.white,
            ),
          ),
        ],
      ),
    ),
  );
}

class _SymbolPainter extends CustomPainter {
  static final _path = parsePath(_symbol);

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..scale(size.width / _symbolGrid)
    ..drawPath(_path, Paint()..color = AppColors.white);

  @override
  bool shouldRepaint(_SymbolPainter old) => false;
}
