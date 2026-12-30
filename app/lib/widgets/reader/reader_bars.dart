import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../models/reader_mode.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_text.dart';
import '../app_icon.dart';
import '../app_menu.dart';
import '../round_icon_button.dart';
import '../section_page.dart';

class ReaderTopBar extends StatelessWidget {
  const ReaderTopBar({
    required this.chapter,
    required this.title,
    required this.mode,
    required this.onMode,
    super.key,
  });

  final String chapter;
  final String title;
  final ReaderMode? mode;
  final ValueChanged<ReaderMode> onMode;

  @override
  Widget build(BuildContext context) {
    final isWide = isWideLayout(context);

    return _Shaded(
      isTop: true,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: isWide
              ? const EdgeInsets.fromLTRB(24, 20, 24, 0)
              : const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            spacing: 8,
            children: [
              RoundIconButton(
                icon: AppIcons.arrowLeft,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.maybePop(context),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isWide ? 360 : double.infinity),
                    child: _buildNames(isWide: isWide),
                  ),
                ),
              ),
              _buildModeMenu(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNames({required bool isWide}) => Container(
    width: isWide ? null : double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(28)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          chapter,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.row.copyWith(color: AppColors.white),
        ),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.chip.copyWith(color: AppColors.textSoft),
        ),
      ],
    ),
  );

  Widget _buildModeMenu() => AppMenu(
    offset: const Offset(-192, 10),
    itemWidth: 224,
    entries: [
      for (final option in ReaderMode.values)
        (
          label: option.label,
          leading: AppIcon(_iconOf(option), size: 22),
          isSelected: option == mode,
          onSelected: () => onMode(option),
        ),
    ],
    builder: (_, toggle) => RoundIconButton(
      icon: _iconOf(mode ?? ReaderMode.strip),
      tooltip: 'Reading mode',
      onPressed: mode == null ? null : toggle,
    ),
  );
}

List<IconPath> _iconOf(ReaderMode mode) =>
    mode == ReaderMode.strip ? AppIcons.swapVertical : AppIcons.swapHorizontal;

class ReaderBottomBar extends StatelessWidget {
  const ReaderBottomBar({
    required this.page,
    required this.pageCount,
    required this.rightToLeft,
    required this.onPage,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  final int page;
  final int pageCount;
  final bool rightToLeft;
  final ValueChanged<int> onPage;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => _Shaded(
    isTop: false,
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Center(
        heightFactor: 1,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(32)),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.5,
            child: Row(
              children: [
                _buildButton(AppIcons.previous, 'Previous chapter', onPrevious),
                Semantics(
                  label: 'Page ${page + 1} of $pageCount',
                  excludeSemantics: true,
                  child: _buildNumber(page + 1, AppColors.white),
                ),
                Expanded(
                  child: _PageSlider(
                    page: page,
                    pageCount: pageCount,
                    rightToLeft: rightToLeft,
                    onChanged: onPage,
                  ),
                ),
                ExcludeSemantics(child: _buildNumber(pageCount, AppColors.textSoft)),
                _buildButton(AppIcons.next, 'Next chapter', onNext),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildButton(List<IconPath> icon, String tooltip, VoidCallback? onPressed) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(fixedSize: const Size.square(52), disabledForegroundColor: AppColors.line),
    icon: AppIcon(icon),
  );

  // As wide as the largest number, so the slider does not move while pages change.
  Widget _buildNumber(int number, Color color) => ConstrainedBox(
    constraints: BoxConstraints(minWidth: 9.0 * '$pageCount'.length),
    child: Text(
      '$number',
      textAlign: TextAlign.center,
      style: AppText.chip.copyWith(color: color, fontFeatures: const [FontFeature.tabularFigures()]),
    ),
  );
}

class _PageSlider extends StatefulWidget {
  const _PageSlider({
    required this.page,
    required this.pageCount,
    required this.rightToLeft,
    required this.onChanged,
  });

  final int page;
  final int pageCount;
  final bool rightToLeft;
  final ValueChanged<int> onChanged;

  @override
  State<_PageSlider> createState() => _PageSliderState();
}

class _PageSliderState extends State<_PageSlider> {
  double? _dragged;

  @override
  Widget build(BuildContext context) {
    final last = widget.pageCount - 1;
    if (last == 0) return const SizedBox.shrink();

    final value = min(_dragged ?? widget.page.toDouble(), last.toDouble());

    return Directionality(
      textDirection: widget.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
      // The slider alone is only as high as its thumb, which is hard to hit.
      child: SizedBox(
        height: 52,
        child: Slider(
          value: value,
          max: last.toDouble(),
          divisions: last,
          label: '${value.round() + 1}',
          semanticFormatterCallback: (value) => 'Page ${value.round() + 1}',
          onChanged: (value) => setState(() => _dragged = value),
          onChangeEnd: (value) {
            setState(() => _dragged = null);
            widget.onChanged(value.round());
          },
        ),
      ),
    );
  }
}

// Darkens the page behind a bar, without catching taps meant for the page.
class _Shaded extends StatelessWidget {
  const _Shaded({required this.isTop, required this.child});

  final bool isTop;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 150 + (isTop ? MediaQuery.paddingOf(context).top : MediaQuery.paddingOf(context).bottom),
    child: Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: isTop ? Alignment.topCenter : Alignment.bottomCenter,
                  end: isTop ? Alignment.bottomCenter : Alignment.topCenter,
                  colors: [Colors.black.withValues(alpha: 0.95), Colors.transparent],
                ),
              ),
            ),
          ),
        ),
        Positioned(left: 0, right: 0, top: isTop ? 0 : null, bottom: isTop ? null : 0, child: child),
      ],
    ),
  );
}
