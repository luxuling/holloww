import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import 'app_icon.dart';
import 'app_menu.dart';

class SortMenu<T> extends StatelessWidget {
  const SortMenu({
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
    super.key,
  });

  final T value;
  final List<T> options;
  final String Function(T option) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => AppMenu(
    entries: [
      for (final option in options)
        (
          label: labelOf(option),
          isSelected: option == value,
          onSelected: () {
            if (option != value) onChanged(option);
          },
        ),
    ],
    builder: (context, toggle) => Tooltip(
      message: 'Sort',
      child: TextButton.icon(
        onPressed: toggle,
        iconAlignment: IconAlignment.end,
        icon: const AppIcon(AppIcons.arrowDown, size: 18),
        label: Text(labelOf(value)),
      ),
    ),
  );
}
