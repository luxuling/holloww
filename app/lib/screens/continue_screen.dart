import 'package:material_ui/material_ui.dart';

import '../models/content.dart';
import '../services/content_service.dart';
import '../services/library_service.dart';
import '../theme/app_icons.dart';
import '../utils/loaders.dart';
import '../utils/resume.dart';
import '../widgets/load_error.dart';
import '../widgets/message_view.dart';
import '../widgets/pattern_art.dart';
import '../widgets/reader/loading_chapter.dart';
import '../widgets/round_icon_button.dart';
import 'reader_screen.dart';

typedef _Resume = ({List<Chapter> chapters, int? index});

// Finds where reading stopped, then becomes the reader.
class ContinueScreen extends StatefulWidget {
  const ContinueScreen({required this.manga, required this.content, required this.library, super.key});

  final MangaInfo manga;
  final ContentService content;
  final LibraryService library;

  @override
  State<ContinueScreen> createState() => _ContinueScreenState();
}

class _ContinueScreenState extends State<ContinueScreen> {
  late final _resume = Loader<_Resume>(() async {
    final chapters = await widget.content.getChapters(widget.manga.sourceId, widget.manga.mangaKey);
    final progress = await widget.library.getAllProgress(widget.manga);

    return (chapters: chapters, index: findResumeIndex(chapters, progress));
  });

  @override
  void dispose() {
    _resume.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _resume,
    builder: (context, _) => switch ((_resume.value, _resume.error)) {
      ((:final chapters, index: final index?), _) => ReaderScreen(
        manga: widget.manga,
        chapters: chapters,
        initialIndex: index,
        content: widget.content,
        library: widget.library,
      ),
      (_Resume(), _) => _buildFrame(
        context,
        const MessageView(
          pattern: Pattern.squares,
          title: 'No chapters',
          message: 'The site no longer lists any chapters for this manga.',
        ),
      ),
      (_, final error?) => _buildFrame(context, LoadError(error: error, onRetry: _resume.load)),
      _ => _buildFrame(context, LoadingChapter(name: widget.manga.title)),
    },
  );

  Widget _buildFrame(BuildContext context, Widget child) => Scaffold(
    backgroundColor: Colors.black,
    body: Stack(
      children: [
        Positioned.fill(child: child),
        Positioned(
          top: 0,
          left: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: RoundIconButton(
                icon: AppIcons.arrowLeft,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
