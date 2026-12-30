import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'app_sheet.dart';

const _tabHeight = 48.0;
const _radius = 28.0;
const _firstTabWidth = 198.0;
const _secondTabWidth = 114.0;

// A card with two tabs, shaped like a folder: the open tab is part of the card. It reaches at least to the end of
// the visible area.
class SliverFolder extends StatelessWidget {
  const SliverFolder({
    required this.labels,
    required this.selected,
    required this.onSelected,
    required this.slivers,
    super.key,
  });

  final (String, String) labels;
  final int selected;
  final ValueChanged<int> onSelected;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) => DecoratedSliver(
    decoration: _FolderDecoration(isFirst: selected == 0),
    sliver: SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: LayoutBuilder(builder: _buildTabs)),
        ...slivers,
        SliverLayoutBuilder(
          builder: (context, constraints) => SliverToBoxAdapter(
            child: SizedBox(
              height: max(
                16 + MediaQuery.paddingOf(context).bottom,
                constraints.viewportMainAxisExtent - constraints.precedingScrollExtent,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildTabs(BuildContext context, BoxConstraints constraints) {
    final widths = _findTabWidths(constraints.maxWidth);

    return Row(
      children: [
        _buildTab(0, labels.$1, widths.first, Alignment.centerLeft),
        _buildTab(1, labels.$2, widths.second, Alignment.center),
      ],
    );
  }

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

({double first, double second}) _findTabWidths(double width) {
  if (width >= wideLayoutWidth) return (first: _firstTabWidth, second: _secondTabWidth);

  final first = width * _firstTabWidth / 380;
  return (first: first, second: width - first);
}

class _FolderDecoration extends Decoration {
  const _FolderDecoration({required this.isFirst});

  final bool isFirst;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _FolderPainter(isFirst: isFirst);

  @override
  bool operator ==(Object other) => other is _FolderDecoration && other.isFirst == isFirst;

  @override
  int get hashCode => isFirst.hashCode;
}

class _FolderPainter extends BoxPainter {
  _FolderPainter({required this.isFirst});

  final bool isFirst;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size!;
    final tabStart = _findTabWidths(size.width).first;
    final isWide = size.width >= wideLayoutWidth;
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

    canvas.drawPath(path.shift(offset), Paint()..color = AppColors.card);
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
}
