import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'app_sheet.dart';
import 'cover_image.dart';

const _tileWidth = 156.0;
const _titleLines = 2;
const _titleGap = 8.0;
const _placeholderOpacity = [1.0, 0.7, 0.4];

typedef CoverCell = ({String title, String? coverUrl, String? tag, VoidCallback onTap});

class CoverGrid extends StatelessWidget {
  const CoverGrid({
    required this.spacing,
    required this.itemCount,
    required this.itemBuilder,
    this.aspectRatio = 156 / 220,
    this.background = AppColors.background,
    super.key,
  });

  final double spacing;
  final double aspectRatio;
  final Color background;
  final int itemCount;
  // Null for a tile that is still loading.
  final CoverCell? Function(int index) itemBuilder;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.crossAxisExtent;
      final isWide = width >= wideLayoutWidth;
      final columns = isWide ? ((width + spacing) / (_tileWidth + spacing)).round() : 3;
      final size = (width - spacing * (columns - 1)) / columns;
      final height = size / aspectRatio;
      final titleHeight =
          MediaQuery.textScalerOf(context).scale(AppText.tile.fontSize!) * AppText.tile.height! * _titleLines;

      return SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: spacing,
          mainAxisSpacing: isWide ? 24 : 16,
          mainAxisExtent: height + _titleGap + titleHeight,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) => switch (itemBuilder(index)) {
          final cell? => _Cell(cell: cell, width: size, height: height, background: background),
          null => _Placeholder(
            width: size,
            height: height,
            opacity: _placeholderOpacity[(index ~/ columns).clamp(0, _placeholderOpacity.length - 1)],
          ),
        },
      );
    },
  );
}

class _Cell extends StatelessWidget {
  const _Cell({required this.cell, required this.width, required this.height, required this.background});

  final CoverCell cell;
  final double width;
  final double height;
  final Color background;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: cell.onTap,
    borderRadius: BorderRadius.circular(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TaggedCover(
          cover: CoverImage(url: cell.coverUrl, width: width, height: height),
          tag: cell.tag,
          background: background,
        ),
        const SizedBox(height: _titleGap),
        Flexible(
          child: Text(
            cell.title,
            maxLines: _titleLines,
            overflow: TextOverflow.ellipsis,
            style: AppText.tile,
          ),
        ),
      ],
    ),
  );
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.width, required this.height, required this.opacity});

  final double width;
  final double height;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.card.withValues(alpha: opacity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
        ),
        const SizedBox(height: 12),
        Container(
          width: width * 0.75,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
        ),
      ],
    );
  }
}
