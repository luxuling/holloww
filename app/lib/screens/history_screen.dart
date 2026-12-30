import 'package:material_ui/material_ui.dart';

import '../services/library_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/app_menu.dart';
import '../widgets/app_sheet.dart';
import '../widgets/cover_image.dart';
import '../widgets/empty_state.dart';
import '../widgets/pattern_art.dart';
import '../widgets/section_page.dart';
import '../widgets/stream_view.dart';
import 'browse_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({required this.library, required this.onOpen, required this.onContinue, super.key});

  final LibraryService library;
  final OpenManga onOpen;
  final OpenManga onContinue;

  Future<void> _remove(BuildContext context, MangaInfo manga) async {
    final confirmed = await showConfirm(
      context,
      title: 'Remove from history?',
      message: '${manga.title} leaves this list. Chapters you have read stay marked as read.',
      confirmLabel: 'Remove',
    );
    if (confirmed) await library.removeFromHistory(manga);
  }

  @override
  Widget build(BuildContext context) => StreamView(
    watch: library.watchHistory,
    empty: SectionPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('History'),
          if (!isWideLayout(context)) const SizedBox(height: 40),
          const Expanded(
            child: EmptyState(
              pattern: Pattern.squares,
              artWidth: 313,
              artHeight: 350,
              opacity: 0.5,
              title: 'Nothing read yet',
              message: 'Chapters you open will appear here.',
            ),
          ),
        ],
      ),
    ),
    builder: (context, items) => SectionPage(
      background: const HeaderPattern(Pattern.grid, width: 313, top: -180, right: -84, opacity: 0.34),
      child: _buildList(context, _groupRows(items, columns: isWideLayout(context) ? 2 : 1)),
    ),
  );

  Widget _buildList(BuildContext context, List<_Row> rows) => ListView.builder(
    itemCount: rows.length + 1,
    itemBuilder: (context, index) {
      if (index == 0) return const SectionTitle('History');

      final row = rows[index - 1];
      final gap = isWideLayout(context) ? 16.0 : 8.0;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (row.startsDay) _DayTitle(day: _dayOf(row.items.first), isFirst: index == 1),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, gap),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: gap,
              children: [
                for (var column = 0; column < row.columns; column++)
                  Expanded(
                    child: column < row.items.length
                        ? _buildCard(context, row.items[column])
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _buildCard(BuildContext context, HistoryItem item) => _HistoryCard(
    item: item,
    onContinue: () => onContinue(item.manga),
    onOpen: () => onOpen(item.manga),
    onRemove: () => _remove(context, item.manga),
  );
}

typedef _Row = ({List<HistoryItem> items, int columns, bool startsDay});

List<_Row> _groupRows(List<HistoryItem> items, {required int columns}) {
  final rows = <_Row>[];

  for (final item in items) {
    final last = rows.lastOrNull;
    final isSameDay = last != null && _dayOf(last.items.first) == _dayOf(item);

    if (isSameDay && last.items.length < columns) {
      last.items.add(item);
    } else {
      rows.add((items: [item], columns: columns, startsDay: !isSameDay));
    }
  }

  return rows;
}

DateTime _timeOf(HistoryItem item) => DateTime.fromMillisecondsSinceEpoch(item.progress.lastReadAt!);

DateTime _dayOf(HistoryItem item) => DateUtils.dateOnly(_timeOf(item));

class _DayTitle extends StatelessWidget {
  const _DayTitle({required this.day, required this.isFirst});

  final DateTime day;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final label = switch (day) {
      _ when day == today => 'Today',
      _ when day == DateUtils.addDaysToDate(today, -1) => 'Yesterday',
      _ => MaterialLocalizations.of(context).formatFullDate(day),
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(24, isFirst ? (isWideLayout(context) ? 4 : 18) : 24, 24, 12),
      child: Semantics(
        header: true,
        child: Text(label, style: AppText.tab.copyWith(color: AppColors.text)),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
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

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onContinue,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
          child: Row(
            children: [
              CoverImage(url: item.manga.coverUrl, width: 60, height: 72),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.manga.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.row.copyWith(color: AppColors.text),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${progress.chapterName}, '
                      '${progress.read ? 'finished' : 'page ${progress.lastPage + 1}'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body.copyWith(color: AppColors.textSoft),
                    ),
                    const SizedBox(height: 3),
                    Text(time, style: AppText.label.copyWith(color: AppColors.textSoft)),
                  ],
                ),
              ),
              MoreMenu(
                tooltip: 'Options for ${item.manga.title}',
                entries: [('Show all chapters', onOpen), ('Remove from history', onRemove)],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
