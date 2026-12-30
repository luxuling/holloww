import 'package:material_ui/material_ui.dart';

import '../models/library_filter.dart';
import '../services/library_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/message_view.dart';
import '../widgets/pattern_art.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/search_field.dart';
import '../widgets/stream_view.dart';
import 'browse_screen.dart';
import 'library_screen.dart';

class LibrarySearchScreen extends StatefulWidget {
  const LibrarySearchScreen({required this.library, required this.onOpen, super.key});

  final LibraryService library;
  final OpenManga onOpen;

  @override
  State<LibrarySearchScreen> createState() => _LibrarySearchScreenState();
}

class _LibrarySearchScreenState extends State<LibrarySearchScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Row(
              spacing: 10,
              children: [
                RoundIconButton(
                  icon: AppIcons.arrowLeft,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => Navigator.pop(context),
                ),
                Expanded(
                  child: SearchField.open(
                    hint: 'Search your library',
                    height: 48,
                    onChanged: (query) => setState(() => _query = query),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamView(
              watch: widget.library.watchLibrary,
              builder: (context, items) => _buildResults(LibraryFilter(query: _query).apply(items)),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildResults(List<LibraryItem> items) => items.isEmpty
      ? MessageView(
          pattern: Pattern.squares,
          title: 'Nothing found',
          message: 'No title in your library matches "$_query".',
        )
      : CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.paddingOf(context).bottom),
              sliver: LibraryGrid(
                items: items,
                onOpen: widget.onOpen,
                spacing: 14,
                background: AppColors.background,
              ),
            ),
          ],
        );
}
