import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../services/cover_cache.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_text.dart';
import 'app_icon.dart';

class CoverImage extends StatelessWidget {
  const CoverImage({
    required this.url,
    required this.width,
    required this.height,
    this.radius = 18,
    super.key,
  });

  final String? url;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    const missing = Center(child: AppIcon(AppIcons.openBook, size: 24, color: AppColors.textSoft));
    final url = this.url;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: width,
        height: height,
        color: AppColors.raised,
        child: url == null
            ? missing
            : CachedNetworkImage(
                imageUrl: url,
                cacheManager: coverCache,
                fit: BoxFit.cover,
                memCacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
                fadeInDuration: const Duration(milliseconds: 150),
                errorWidget: (_, _, _) => missing,
              ),
      ),
    );
  }
}

// Cuts the lower right corner out of a cover, so its color must be the one behind the cover.
class TaggedCover extends StatelessWidget {
  const TaggedCover({required this.cover, required this.tag, required this.background, super.key});

  final CoverImage cover;
  final String? tag;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final tag = this.tag;
    if (tag == null) return cover;

    final isLarge = cover.width > 125;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        cover,
        // Half a pixel further out, or a line of the cover shows beside the tag.
        Positioned(
          right: -0.5,
          bottom: -0.5,
          child: Container(
            constraints: BoxConstraints(maxWidth: cover.width),
            padding: isLarge
                ? const EdgeInsets.fromLTRB(16, 8, 16, 9)
                : const EdgeInsets.fromLTRB(12, 5, 12, 6),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.only(topLeft: Radius.circular(isLarge ? 16 : 14)),
            ),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.5,
              child: Text(tag, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.label),
            ),
          ),
        ),
      ],
    );
  }
}
