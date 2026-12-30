import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'pattern_art.dart';

const _fade = 130.0;

// A whole section with nothing in it yet.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.pattern,
    required this.artWidth,
    required this.artHeight,
    required this.opacity,
    required this.title,
    required this.message,
    this.action,
    super.key,
  });

  final Pattern pattern;
  final double artWidth;
  final double artHeight;
  final double opacity;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: min(artHeight, constraints.maxHeight * 0.6),
            child: ClipRect(
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Positioned(
                    top: 0,
                    child: PatternArt(pattern, width: artWidth, opacity: opacity),
                  ),
                  const Positioned(left: 0, right: 0, bottom: 0, height: _fade, child: _Fade()),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: AppText.title.copyWith(color: AppColors.white),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                message,
                style: AppText.body.copyWith(color: AppColors.textSoft),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          if (action case final action?) ...[
            const SizedBox(height: 24),
            Center(
              child: ConstrainedBox(constraints: const BoxConstraints(minWidth: 184), child: action),
            ),
          ],
        ],
      ),
    ),
  );
}

class _Fade extends StatelessWidget {
  const _Fade();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.background.withValues(alpha: 0), AppColors.background],
        stops: const [0, 0.9],
      ),
    ),
  );
}
