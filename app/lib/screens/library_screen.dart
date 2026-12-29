import 'package:material_ui/material_ui.dart';

import '../services/library_service.dart';
import '../widgets/message_view.dart';
import '../widgets/stream_list.dart';
import 'browse_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({required this.library, required this.onOpen, super.key});

  final LibraryService library;
  final OpenManga onOpen;

  @override
  Widget build(BuildContext context) => StreamList(
    watch: library.watchLibrary,
    empty: const MessageView(
      icon: Icons.collections_bookmark_outlined,
      title: 'Your library is empty',
      message: 'Find something to read in Browse and add it here.',
    ),
    itemBuilder: (entry) => ListTile(title: Text(entry.title), onTap: () => onOpen(entry.info)),
  );
}
