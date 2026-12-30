import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';

enum Pattern {
  grid(width: 450.3, height: 704),
  squares(width: 313.04, height: 312),
  star(width: 264.88, height: 264);

  const Pattern({required this.width, required this.height});

  final double width;
  final double height;
}

class PatternArt extends StatelessWidget {
  const PatternArt(this.pattern, {required this.width, required this.opacity, super.key});

  final Pattern pattern;
  final double width;
  final double opacity;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/patterns/${pattern.name}.webp',
    width: width,
    height: width * pattern.height / pattern.width,
    fit: BoxFit.fill,
    opacity: AlwaysStoppedAnimation(opacity),
    excludeFromSemantics: true,
  );
}

// A pattern behind a heading, fading out below it.
class HeaderPattern extends StatelessWidget {
  const HeaderPattern(
    this.pattern, {
    required this.width,
    required this.top,
    this.right,
    required this.opacity,
    this.fadeStart = 110,
    this.fadeHeight = 110,
    super.key,
  });

  final Pattern pattern;
  final double width;
  final double top;
  // Null centers the pattern.
  final double? right;
  final double opacity;
  final double fadeStart;
  final double fadeHeight;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ClipRect(
      child: SizedBox(
        height: fadeStart + fadeHeight,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: top,
              right: right,
              child: PatternArt(pattern, width: width, opacity: opacity),
            ),
            Positioned(
              top: fadeStart,
              left: 0,
              right: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.background.withValues(alpha: 0), AppColors.background],
                    stops: const [0, 0.75],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
