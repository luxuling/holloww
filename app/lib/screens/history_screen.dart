import 'package:material_ui/material_ui.dart';

import '../services/library_service.dart';
import '../widgets/cover_image.dart';
import '../widgets/message_view.dart';
import '../widgets/stream_view.dart';
import 'browse_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({required this.library, required this.onOpen, required this.onContinue, super.key});

  final LibraryService library;
  final OpenManga onOpen;
  final OpenManga onContinue;

  Future<void> _remove(BuildContext context, MangaInfo manga) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove from history?'),
        content: Text('${manga.title} leaves this list. Chapters you have read stay marked as read.'),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
        ],
      ),
    );
    if (confirmed == true) await library.removeFromHistory(manga);
  }

  @override
  Widget build(BuildContext context) => StreamView(
    watch: library.watchHistory,
    empty: const MessageView(
      icon: Icons.history,
      title: 'Nothing read yet',
      message: 'Chapters you open will appear here.',
    ),
    builder: (context, items) => ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        final day = _dayOf(items[index]);
        final startsDay = index == 0 || _dayOf(items[index - 1]) != day;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (startsDay) _DayTitle(day: day),
            _HistoryTile(
              item: items[index],
              onContinue: () => onContinue(items[index].manga),
              onOpen: () => onOpen(items[index].manga),
              onRemove: () => _remove(context, items[index].manga),
            ),
          ],
        );
      },
    ),
  );
}

DateTime _timeOf(HistoryItem item) => DateTime.fromMillisecondsSinceEpoch(item.progress.lastReadAt!);

DateTime _dayOf(HistoryItem item) => DateUtils.dateOnly(_timeOf(item));

class _DayTitle extends StatelessWidget {
  const _DayTitle({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final label = switch (day) {
      _ when day == today => 'Today',
      _ when day == DateUtils.addDaysToDate(today, -1) => 'Yesterday',
      _ => MaterialLocalizations.of(context).formatFullDate(day),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Semantics(header: true, child: Text(label, style: Theme.of(context).textTheme.titleSmall)),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.item,
    required this.onContinue,
    required this.onOpen,
    required this.onRemove,
  });

  final HistoryItem item;
  final VoidCallback onContinue;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final progress = item.progress;
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(_timeOf(item)),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

    return ListTile(
      onTap: onContinue,
      minTileHeight: 80,
      leading: CoverImage(url: item.manga.coverUrl, width: 44),
      title: Text(item.manga.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          progress.chapterName,
          if (progress.read) 'finished' else 'page ${progress.lastPage + 1}',
          time,
        ].join(', '),
      ),
      trailing: PopupMenuButton<VoidCallback>(
        tooltip: 'Options for ${item.manga.title}',
        onSelected: (action) => action(),
        itemBuilder: (_) => [
          PopupMenuItem(value: onOpen, child: const Text('Show all chapters')),
          PopupMenuItem(value: onRemove, child: const Text('Remove from history')),
        ],
      ),
    );
  }
}
