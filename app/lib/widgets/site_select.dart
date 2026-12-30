import 'package:material_ui/material_ui.dart';

import '../models/content.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_text.dart';
import 'app_icon.dart';
import 'app_menu.dart';
import 'app_sheet.dart';
import 'section_page.dart';

const _knownLogos = {'komiku', 'kiryuu', 'shinigami'};

class SiteSelect extends StatelessWidget {
  const SiteSelect({required this.sources, required this.selected, required this.onSelected, super.key});

  final List<Source> sources;
  final Source selected;
  final ValueChanged<Source> onSelected;

  Future<void> _openSheet(BuildContext context) async {
    final source = await showAppSheet<Source>(
      context,
      builder: (_) => _SiteSheet(sources: sources, selected: selected),
    );
    if (source != null) onSelected(source);
  }

  @override
  Widget build(BuildContext context) {
    if (!isWideLayout(context)) return _buildButton(() => _openSheet(context));

    return AppMenu(
      offset: const Offset(0, 8),
      entries: [
        for (final source in sources)
          (
            label: source.name,
            leading: SiteLogo(source: source, size: 40),
            isSelected: source == selected,
            onSelected: () => onSelected(source),
          ),
      ],
      builder: (_, toggle) => _buildButton(toggle),
    );
  }

  Widget _buildButton(VoidCallback onPressed) => Tooltip(
    message: 'Choose a site',
    child: TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: AppColors.raised,
        foregroundColor: AppColors.white,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.only(left: 10, right: 12),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          SiteLogo(source: selected, size: 24),
          Flexible(child: Text(selected.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
          const AppIcon(AppIcons.arrowDown, size: 18, color: AppColors.text),
        ],
      ),
    ),
  );
}

class SiteLogo extends StatelessWidget {
  const SiteLogo({required this.source, required this.size, super.key});

  final Source source;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.3),
      child: _knownLogos.contains(source.id)
          ? Image.asset('assets/sources/${source.id}.webp', width: size, height: size)
          : Container(
              width: size,
              height: size,
              color: AppColors.line,
              alignment: Alignment.center,
              child: Text(
                source.name.characters.first.toUpperCase(),
                textScaler: TextScaler.noScaling,
                style: AppText.row.copyWith(color: AppColors.white, fontSize: size * 0.4),
              ),
            ),
    ),
  );
}

class _SiteSheet extends StatelessWidget {
  const _SiteSheet({required this.sources, required this.selected});

  final List<Source> sources;
  final Source selected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(8, 26, 8, 8),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 12),
          child: Semantics(
            header: true,
            child: Text('Choose a site', style: AppText.title.copyWith(color: AppColors.white)),
          ),
        ),
        for (final source in sources)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Semantics(
              selected: source == selected,
              child: TextButton(
                onPressed: () => Navigator.pop(context, source),
                style: TextButton.styleFrom(
                  backgroundColor: source == selected ? AppColors.raised : null,
                  foregroundColor: AppColors.white,
                  textStyle: AppText.row,
                  minimumSize: const Size.fromHeight(60),
                  padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
                ),
                child: Row(
                  children: [
                    SiteLogo(source: source, size: 40),
                    const SizedBox(width: 14),
                    Expanded(child: Text(source.name)),
                    if (source == selected) const AppIcon(AppIcons.check, size: 28),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
