import 'package:material_ui/material_ui.dart';

import '../theme/app_text.dart';
import 'cover_image.dart';

const _maxCellWidth = 160.0;
const _spacing = 12.0;
const _edge = 16.0;
const _titleLines = 2;

typedef CoverCell = ({String title, String? coverUrl, Widget? badge, VoidCallback onTap});

class CoverGrid extends StatelessWidget {
  const CoverGrid({required this.width, required this.itemCount, required this.itemBuilder, super.key});

  final double width;
  final int itemCount;
  final CoverCell Function(int index) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final columns = ((width - _edge * 2 + _spacing) / (_maxCellWidth + _spacing)).ceil().clamp(2, 20);
    final cellWidth = (width - _edge * 2 - _spacing * (columns - 1)) / columns;
    final style = AppText.tile;
    final titleHeight = MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height! * _titleLines;

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: _edge, vertical: _spacing),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: _spacing,
          mainAxisSpacing: _spacing,
          mainAxisExtent: cellWidth / CoverImage.aspectRatio + titleHeight + 10,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) => _Cell(cell: itemBuilder(index), width: cellWidth, style: style),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.cell, required this.width, required this.style});

  final CoverCell cell;
  final double width;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: cell.onTap,
    borderRadius: BorderRadius.circular(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            CoverImage(url: cell.coverUrl, width: width),
            if (cell.badge case final badge?) Positioned(top: 4, right: 4, child: badge),
          ],
        ),
        const SizedBox(height: 8),
        Flexible(
          child: Text(cell.title, maxLines: _titleLines, overflow: TextOverflow.ellipsis, style: style),
        ),
      ],
    ),
  );
}
