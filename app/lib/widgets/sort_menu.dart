import 'package:material_ui/material_ui.dart';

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
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final option in options)
        MenuItemButton(
          onPressed: option == value ? () {} : () => onChanged(option),
          trailingIcon: option == value ? const Icon(Icons.check, semanticLabel: 'Selected') : null,
          child: Text(labelOf(option)),
        ),
    ],
    builder: (context, menu, _) => Tooltip(
      message: 'Sort',
      child: TextButton.icon(
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        icon: const Icon(Icons.swap_vert),
        label: Text(labelOf(value)),
      ),
    ),
  );
}
