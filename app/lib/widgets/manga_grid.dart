import 'package:material_ui/material_ui.dart';

import '../models/content.dart';
import '../utils/loaders.dart';
import 'cover_grid.dart';
import 'load_error.dart';
import 'message_view.dart';
import 'pattern_art.dart';
import 'section_page.dart';

// How close to the end the next page starts loading.
const _itemsAhead = 12;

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
          pattern: Pattern.squares,
          title: 'Nothing found',
          message: 'Try another title or another source.',
        );
      }
      if (loader.items.isEmpty) {
        return error == null ? const LoadingGrid() : LoadError(error: error, onRetry: loader.loadNext);
      }

      return _buildGrid(context, error);
    },
  );

  Widget _buildGrid(BuildContext context, Object? error) => CustomScrollView(
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        sliver: CoverGrid(
          spacing: _spacingOf(context),
          itemCount: loader.items.length,
          itemBuilder: (index) {
            if (index >= loader.items.length - _itemsAhead && loader.error == null) {
              WidgetsBinding.instance.addPostFrameCallback((_) => loader.loadNext());
            }
            final manga = loader.items[index];

            return (title: manga.title, coverUrl: manga.coverUrl, tag: null, onTap: () => onOpen(manga));
          },
        ),
      ),
      if (error != null)
        SliverToBoxAdapter(
          child: LoadError(error: error, onRetry: loader.loadNext, showArt: false),
        )
      else if (loader.isLoading)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      SliverPadding(padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom)),
    ],
  );
}

double _spacingOf(BuildContext context) => isWideLayout(context) ? 16 : 7;

class LoadingGrid extends StatelessWidget {
  const LoadingGrid({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    liveRegion: true,
    child: CustomScrollView(
      physics: const NeverScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: CoverGrid(spacing: _spacingOf(context), itemCount: 18, itemBuilder: (_) => null),
        ),
      ],
    ),
  );
}
