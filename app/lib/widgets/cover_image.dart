import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import 'app_icon.dart';

// The default cache keeps 200 files, so a larger library would lose its covers offline.
final _covers = CacheManager(
  Config('covers', stalePeriod: const Duration(days: 60), maxNrOfCacheObjects: 2000),
);

class CoverImage extends StatelessWidget {
  const CoverImage({required this.url, required this.width, super.key});

  static const aspectRatio = 2 / 3;

  final String? url;
  final double width;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final missing = Center(child: AppIcon(AppIcons.openBook, size: 24, color: colors.onSurfaceVariant));
    final url = this.url;

    return ClipRRect(
      borderRadius: BorderRadius.circular(width < 60 ? 14 : 18),
      child: Container(
        width: width,
        height: width / aspectRatio,
        color: colors.surfaceContainerHighest,
        child: url == null
            ? missing
            : CachedNetworkImage(
                imageUrl: url,
                cacheManager: _covers,
                fit: BoxFit.cover,
                memCacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
                fadeInDuration: const Duration(milliseconds: 150),
                errorWidget: (_, _, _) => missing,
              ),
      ),
    );
  }
}
