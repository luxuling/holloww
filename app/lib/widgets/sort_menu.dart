import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'app_icon.dart';
import 'app_menu.dart';
import 'round_icon_button.dart';

class SortMenu<T> extends StatelessWidget {
  const SortMenu({
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
    this.isCompact = false,
    super.key,
  });

  final T value;
  final List<T> options;
  final String Function(T option) labelOf;
  final ValueChanged<T> onChanged;
  final bool isCompact;

  @override
  Widget build(BuildContext context) => AppMenu(
    entries: [
      for (final option in options)
        (
          label: labelOf(option),
          leading: null,
          isSelected: option == value,
          onSelected: () {
            if (option != value) onChanged(option);
          },
        ),
    ],
    builder: (context, toggle) => isCompact
        ? RoundIconButton(
            icon: AppIcons.sort,
            tooltip: 'Sort',
            onPressed: toggle,
            color: AppColors.well,
            size: 44,
          )
        : Tooltip(
            message: 'Sort',
            child: TextButton.icon(
              onPressed: toggle,
              style: TextButton.styleFrom(padding: const EdgeInsets.only(left: 12)),
              iconAlignment: IconAlignment.end,
              icon: const AppIcon(AppIcons.arrowDown, size: 18),
              label: Text(labelOf(value)),
            ),
          ),
  );
}
