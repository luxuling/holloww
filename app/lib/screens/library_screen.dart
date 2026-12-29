import 'package:material_ui/material_ui.dart';

import '../services/library_service.dart';
import '../widgets/message_view.dart';
import '../widgets/stream_list.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({required this.library, super.key});

  final LibraryService library;

  @override
  Widget build(BuildContext context) => StreamList(
    watch: library.watchLibrary,
    empty: const MessageView(
      icon: Icons.collections_bookmark_outlined,
      title: 'Your library is empty',
      message: 'Manga you add will appear here.',
    ),
    itemBuilder: (entry) => ListTile(title: Text(entry.title)),
  );
}
