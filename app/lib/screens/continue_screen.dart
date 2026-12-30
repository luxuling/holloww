import 'package:material_ui/material_ui.dart';

import '../models/content.dart';
import '../services/content_service.dart';
import '../services/library_service.dart';
import '../utils/loaders.dart';
import '../utils/resume.dart';
import '../widgets/load_error.dart';
import '../widgets/message_view.dart';
import '../widgets/pattern_art.dart';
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
      (_Resume(), _) => Scaffold(
        appBar: AppBar(title: Text(widget.manga.title)),
        body: const MessageView(
          pattern: Pattern.squares,
          title: 'No chapters',
          message: 'The site no longer lists any chapters for this manga.',
        ),
      ),
      (_, final error) => Scaffold(
        appBar: AppBar(title: Text(widget.manga.title)),
        body: error == null
            ? const Center(child: CircularProgressIndicator())
            : LoadError(error: error, onRetry: _resume.load),
      ),
    },
  );
}
