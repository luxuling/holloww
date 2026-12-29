import 'package:material_ui/material_ui.dart';

import '../services/library_service.dart';
import '../widgets/message_view.dart';
import '../widgets/stream_list.dart';
import 'browse_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({required this.library, required this.onOpen, super.key});

  final LibraryService library;
  final OpenManga onOpen;

  @override
  Widget build(BuildContext context) => StreamList(
    watch: library.watchHistory,
    empty: const MessageView(
      icon: Icons.history,
      title: 'Nothing read yet',
      message: 'Chapters you open will appear here.',
    ),
    itemBuilder: (item) => ListTile(
      title: Text(item.manga.title),
      subtitle: Text('${item.progress.chapterName}, page ${item.progress.lastPage + 1}'),
      onTap: () => onOpen(item.manga.info),
    ),
  );
}
