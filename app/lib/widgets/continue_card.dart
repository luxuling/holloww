import 'package:material_ui/material_ui.dart';

import '../services/library_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_text.dart';
import 'app_icon.dart';
import 'ascii_cover.dart';
import 'section_page.dart';

const _artOffset = -34.0;

class ContinueCard extends StatelessWidget {
  const ContinueCard({required this.item, required this.onContinue, super.key});

  final HistoryItem item;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final isWide = isWideLayout(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isWide) Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 18), child: _buildTitle()),
        Container(
          margin: EdgeInsets.only(left: 16, top: isWide ? 16 : 0, right: 16),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(28)),
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                _buildArt(constraints.maxWidth, isWide: isWide),
                Positioned.fill(top: isWide ? 102 : 110, child: const _Shade()),
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: isWide ? 220 : 228),
                  child: isWide ? _buildWideContent() : _buildContent(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildArt(double width, {required bool isWide}) => Positioned(
    top: _artOffset,
    left: isWide ? null : -4,
    right: isWide ? 68 : null,
    child: AsciiCover(url: item.manga.coverUrl, width: isWide ? 388 : width + 8),
  );

  Widget _buildTitle() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Continue reading', style: AppText.body.copyWith(color: AppColors.textSoft)),
      const SizedBox(height: 2),
      Text(
        item.manga.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppText.display.copyWith(color: AppColors.white),
      ),
    ],
  );

  Widget _buildContent() => Align(
    alignment: Alignment.bottomCenter,
    heightFactor: 1,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 160, 16, 16),
      child: SizedBox(width: double.infinity, child: _buildProgress()),
    ),
  );

  Widget _buildWideContent() => Padding(
    padding: const EdgeInsets.fromLTRB(28, 28, 24, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FractionallySizedBox(widthFactor: 0.6, alignment: Alignment.centerLeft, child: _buildTitle()),
        const SizedBox(height: 60),
        _buildProgress(),
      ],
    ),
  );

  Widget _buildProgress() {
    final progress = item.progress;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              progress.chapterName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.title.copyWith(color: AppColors.text),
            ),
            Text(
              progress.read ? 'Finished' : 'Stopped at page ${progress.lastPage + 1}',
              style: AppText.body.copyWith(color: AppColors.textSoft),
            ),
          ],
        ),
        FilledButton.icon(
          onPressed: onContinue,
          icon: const AppIcon(AppIcons.play, size: 18),
          label: const Text('Continue'),
        ),
      ],
    );
  }
}

class _Shade extends StatelessWidget {
  const _Shade();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.card.withValues(alpha: 0), AppColors.card],
          stops: const [0, 0.55],
        ),
      ),
    ),
  );
}
