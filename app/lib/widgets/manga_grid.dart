import 'package:material_ui/material_ui.dart';

import '../models/content.dart';
import '../utils/loaders.dart';
import 'cover_image.dart';
import 'load_error.dart';
import 'message_view.dart';

const _maxCellWidth = 160.0;
const _spacing = 12.0;
const _titleLines = 2;

class MangaGrid extends StatelessWidget {
  const MangaGrid({required this.loader, required this.onOpen, super.key});

  final PagedLoader<MangaSummary> loader;
  final ValueChanged<MangaSummary> onOpen;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: loader,
    builder: (context, _) {
      final error = loader.error;
      if (loader.isEmpty) {
        return const MessageView(
          icon: Icons.search_off,
          title: 'Nothing found',
          message: 'Try another title or another source.',
        );
      }
      if (loader.items.isEmpty) {
        return error == null
            ? const Center(child: CircularProgressIndicator())
            : LoadError(error: error, onRetry: loader.loadNext);
      }

      return LayoutBuilder(
        builder: (context, constraints) => _buildGrid(context, constraints.maxWidth, error),
      );
    },
  );

  Widget _buildGrid(BuildContext context, double width, Object? error) {
    final columns = ((width - _spacing) / (_maxCellWidth + _spacing)).ceil().clamp(2, 20);
    final cellWidth = (width - _spacing * (columns + 1)) / columns;
    final titleStyle = Theme.of(context).textTheme.bodyMedium!;
    final titleHeight =
        MediaQuery.textScalerOf(context).scale(titleStyle.fontSize!) * titleStyle.height! * _titleLines;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(_spacing),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: _spacing,
              mainAxisSpacing: _spacing,
              mainAxisExtent: cellWidth / CoverImage.aspectRatio + titleHeight + 8,
            ),
            itemCount: loader.items.length,
            itemBuilder: (context, index) {
              if (index >= loader.items.length - columns * 2 && loader.error == null) {
                WidgetsBinding.instance.addPostFrameCallback((_) => loader.loadNext());
              }
              final manga = loader.items[index];

              return _MangaCell(
                manga: manga,
                width: cellWidth,
                style: titleStyle,
                onTap: () => onOpen(manga),
              );
            },
          ),
        ),
        if (error != null)
          SliverToBoxAdapter(
            child: LoadError(error: error, onRetry: loader.loadNext),
          )
        else if (loader.isLoading)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
      ],
    );
  }
}

class _MangaCell extends StatelessWidget {
  const _MangaCell({required this.manga, required this.width, required this.style, required this.onTap});

  final MangaSummary manga;
  final double width;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CoverImage(url: manga.coverUrl, width: width),
        const SizedBox(height: 6),
        Flexible(
          child: Text(manga.title, maxLines: _titleLines, overflow: TextOverflow.ellipsis, style: style),
        ),
      ],
    ),
  );
}
