import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_text.dart';
import 'app_icon.dart';
import 'app_logo.dart';

// Larger labels would push the last item off a small phone.
const _maxTextScale = 1.3;

typedef Destination = ({String label, List<IconPath> icon, List<IconPath> selectedIcon});

class FloatingNavigation extends StatelessWidget {
  const FloatingNavigation({
    required this.destinations,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<Destination> destinations;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewPaddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: inset == 0 ? 20 : inset + 8),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxTextScale,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: DecoratedBox(
                decoration: const ShapeDecoration(color: AppColors.navigation, shape: StadiumBorder()),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      for (final (index, destination) in destinations.indexed)
                        if (index == selected)
                          Flexible(child: _buildItem(index, destination))
                        else
                          _buildItem(index, destination),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(int index, Destination destination) => _NavigationItem(
    destination: destination,
    isSelected: index == selected,
    showLabel: index == selected,
    height: 52,
    gap: 8,
    padding: index == selected ? const EdgeInsets.only(left: 14, right: 18) : EdgeInsets.zero,
    onTap: () => onSelected(index),
  );
}

class Sidebar extends StatelessWidget {
  const Sidebar({required this.destinations, required this.selected, required this.onSelected, super.key});

  final List<Destination> destinations;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    width: 200,
    margin: const EdgeInsets.fromLTRB(16, 16, 8, 16),
    decoration: const BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.all(Radius.circular(28)),
    ),
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 24, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 12, bottom: 22),
              child: Align(alignment: Alignment.centerLeft, child: AppLogo()),
            ),
            for (final (index, destination) in destinations.indexed)
              _NavigationItem(
                destination: destination,
                isSelected: index == selected,
                showLabel: true,
                height: 48,
                gap: 12,
                padding: const EdgeInsets.only(left: 14, right: 16),
                onTap: () => onSelected(index),
              ),
          ],
        ),
      ),
    ),
  );
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.destination,
    required this.isSelected,
    required this.showLabel,
    required this.height,
    required this.gap,
    required this.padding,
    required this.onTap,
  });

  final Destination destination;
  final bool isSelected;
  final bool showLabel;
  final double height;
  final double gap;
  final EdgeInsets padding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected ? AppColors.background : AppColors.text;
    final button = TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: foreground,
        backgroundColor: isSelected ? AppColors.white : null,
        textStyle: AppText.row,
        minimumSize: Size.square(height),
        padding: padding,
        alignment: showLabel ? Alignment.centerLeft : Alignment.center,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ).copyWith(backgroundColor: isSelected ? _selectedColor : null),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(
            isSelected ? destination.selectedIcon : destination.icon,
            size: 24,
            color: foreground,
            semanticLabel: showLabel ? null : destination.label,
          ),
          if (showLabel) ...[
            SizedBox(width: gap),
            Flexible(child: Text(destination.label, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
        ],
      ),
    );

    return Semantics(
      selected: isSelected,
      child: showLabel
          ? button
          : Tooltip(message: destination.label, excludeFromSemantics: true, child: button),
    );
  }
}

final _selectedColor = WidgetStateProperty.resolveWith(
  (states) => states.contains(WidgetState.focused) ? AppColors.silver : AppColors.white,
);
