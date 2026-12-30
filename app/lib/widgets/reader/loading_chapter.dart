import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../pattern_art.dart';

class LoadingChapter extends StatelessWidget {
  const LoadingChapter({required this.name, super.key});

  final String name;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Expanded(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
                stops: [0, 0.25, 0.75, 1],
              ).createShader(bounds),
              child: const FittedBox(
                fit: BoxFit.fitHeight,
                clipBehavior: Clip.hardEdge,
                child: PatternArt(Pattern.grid, width: 450, opacity: 0.75),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('Loading', style: AppText.body.copyWith(color: AppColors.textSoft)),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppText.h1.copyWith(color: AppColors.white),
            ),
          ),
        ],
      ),
    ),
  );
}
