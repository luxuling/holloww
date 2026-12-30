import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';
import '../models/content.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_text.dart';
import '../utils/format.dart';
import 'app_icon.dart';
import 'app_menu.dart';

class ChapterRow extends StatelessWidget {
  const ChapterRow({
    required this.chapter,
    required this.progress,
    required this.isNext,
    required this.now,
    required this.onOpen,
    required this.onMark,
    required this.onMarkEarlier,
    super.key,
  });

  final Chapter chapter;
  final ChapterProgress? progress;
  final bool isNext;
  final DateTime now;
  final VoidCallback onOpen;
  final ValueChanged<bool> onMark;
  final VoidCallback onMarkEarlier;

  @override
  Widget build(BuildContext context) {
    final isRead = progress?.read ?? false;

    return ContextMenu(
      entries: [
        (isRead ? 'Mark as unread' : 'Mark as read', () => onMark(!isRead)),
        ('Mark this and earlier as read', onMarkEarlier),
      ],
      child: Material(
        color: AppColors.well,
        borderRadius: BorderRadius.circular(32),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
            child: Row(
              spacing: 12,
              children: [
                _buildState(isRead: isRead),
                Expanded(
                  child: Text(
                    chapter.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.row.copyWith(color: AppColors.text),
                  ),
                ),
                if (_describe(context, isRead: isRead) case (final text, final color)?)
                  Flexible(
                    flex: 0,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Text(text, style: AppText.body.copyWith(color: color)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildState({required bool isRead}) {
    final (icon, foreground, background) = switch (isRead) {
      true when !isNext => (AppIcons.check, AppColors.textSoft, AppColors.card),
      _ when isNext => (AppIcons.play, AppColors.background, AppColors.white),
      _ => (AppIcons.openBook, AppColors.text, AppColors.raised),
    };

    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: AppIcon(icon, size: icon == AppIcons.check ? 36 : 24, color: foreground),
    );
  }

  (String, Color)? _describe(BuildContext context, {required bool isRead}) {
    final lastPage = progress?.lastPage ?? 0;
    if (isRead) return ('Finished', AppColors.textSoft);
    if (lastPage > 0) return ('Page ${lastPage + 1}', AppColors.white);

    final date = chapter.publishedAt;
    if (date == null) return null;

    return (formatAgo(date, now, MaterialLocalizations.of(context).formatShortDate), AppColors.textSoft);
  }
}

class LoadingRows extends StatelessWidget {
  const LoadingRows({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    liveRegion: true,
    child: Column(
      spacing: 8,
      children: [
        for (final opacity in [1.0, 0.8, 0.6, 0.4, 0.2])
          Container(
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.well.withValues(alpha: opacity),
              borderRadius: BorderRadius.circular(32),
            ),
          ),
      ],
    ),
  );
}
