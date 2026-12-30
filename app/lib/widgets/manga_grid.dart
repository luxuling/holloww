import 'package:material_ui/material_ui.dart';

import '../models/content.dart';
import '../utils/loaders.dart';
import 'cover_grid.dart';
import 'load_error.dart';
import 'message_view.dart';
import 'pattern_art.dart';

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
    return CustomScrollView(
      slivers: [
        CoverGrid(
          width: width,
          itemCount: loader.items.length,
          itemBuilder: (index) {
            if (index >= loader.items.length - _itemsAhead && loader.error == null) {
              WidgetsBinding.instance.addPostFrameCallback((_) => loader.loadNext());
            }
            final manga = loader.items[index];

            return (title: manga.title, coverUrl: manga.coverUrl, badge: null, onTap: () => onOpen(manga));
          },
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
}
