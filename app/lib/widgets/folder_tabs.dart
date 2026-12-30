import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'app_sheet.dart';

const _tabHeight = 48.0;
const _radius = 28.0;
const _firstTabWidth = 198.0;
const _secondTabWidth = 114.0;

// A card with two tabs, shaped like a folder: the open tab is part of the card.
class FolderTabs extends StatelessWidget {
  const FolderTabs({
    required this.labels,
    required this.selected,
    required this.onSelected,
    required this.child,
    super.key,
  });

  final (String, String) labels;
  final int selected;
  final ValueChanged<int> onSelected;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final isWide = width >= wideLayoutWidth;
      final firstWidth = isWide ? _firstTabWidth : width * _firstTabWidth / 380;
      final secondWidth = isWide ? _secondTabWidth : width - firstWidth;

      return CustomPaint(
        painter: _FolderPainter(isFirst: selected == 0, tabStart: firstWidth, isWide: isWide),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _buildTab(0, labels.$1, firstWidth, Alignment.centerLeft),
                _buildTab(1, labels.$2, secondWidth, Alignment.center),
              ],
            ),
            Expanded(child: child),
          ],
        ),
      );
    },
  );

  Widget _buildTab(int index, String label, double width, Alignment alignment) => SizedBox(
    width: width,
    child: Semantics(
      selected: index == selected,
      child: TextButton(
        onPressed: () => onSelected(index),
        style: TextButton.styleFrom(
          minimumSize: const Size(0, _tabHeight),
          padding: EdgeInsets.symmetric(horizontal: index == 0 ? _radius : 8),
          alignment: alignment,
          foregroundColor: index == selected ? AppColors.text : AppColors.textSoft,
          textStyle: AppText.tab,
        ),
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ),
  );
}

class _FolderPainter extends CustomPainter {
  _FolderPainter({required this.isFirst, required this.tabStart, required this.isWide});

  final bool isFirst;
  final double tabStart;
  final bool isWide;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (isFirst) {
      path
        ..moveTo(0, _radius)
        ..cubicTo(0, 12.5, 12.5, 0, _radius, 0);
      _descend(path, tabStart - 62);
      _topRight(path, size.width);
    } else {
      path
        ..moveTo(0, _tabHeight + _radius)
        ..cubicTo(0, _tabHeight + 12.5, 12.5, _tabHeight, _radius, _tabHeight);
      _climb(path, isWide ? tabStart + 12 : tabStart + 34);
      if (isWide) {
        _descend(path, tabStart + 102);
        _topRight(path, size.width);
      } else {
        path
          ..lineTo(size.width - _radius, 0)
          ..cubicTo(size.width - 12.5, 0, size.width, 12.5, size.width, _radius);
      }
    }
    _bottom(path, size);

    canvas.drawPath(path, Paint()..color = AppColors.card);
  }

  void _climb(Path path, double x) => path
    ..lineTo(x - 56, _tabHeight)
    ..cubicTo(x - 38, _tabHeight, x - 30, 37, x - 26, 22)
    ..cubicTo(x - 22, 9, x - 16, 0, x, 0);

  void _descend(Path path, double x) => path
    ..lineTo(x, 0)
    ..cubicTo(x + 16, 0, x + 22, 9, x + 26, 22)
    ..cubicTo(x + 30, 37, x + 38, _tabHeight, x + 56, _tabHeight);

  void _topRight(Path path, double width) => path
    ..lineTo(width - _radius, _tabHeight)
    ..cubicTo(width - 12.5, _tabHeight, width, _tabHeight + 12.5, width, _tabHeight + _radius);

  void _bottom(Path path, Size size) => path
    ..lineTo(size.width, size.height - _radius)
    ..cubicTo(
      size.width,
      size.height - 12.5,
      size.width - 12.5,
      size.height,
      size.width - _radius,
      size.height,
    )
    ..lineTo(_radius, size.height)
    ..cubicTo(12.5, size.height, 0, size.height - 12.5, 0, size.height - _radius)
    ..close();

  @override
  bool shouldRepaint(_FolderPainter old) =>
      old.isFirst != isFirst || old.tabStart != tabStart || old.isWide != isWide;
}
