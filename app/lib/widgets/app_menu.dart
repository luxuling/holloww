import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'app_icon.dart';

// Menu buttons sit at the right edge, where a menu would otherwise touch the side of the screen.
const _offset = Offset(-144, 4);

typedef MenuEntry = ({String label, bool isSelected, VoidCallback onSelected});

class AppMenu extends StatefulWidget {
  const AppMenu({required this.entries, required this.builder, super.key});

  final List<MenuEntry> entries;
  final Widget Function(BuildContext context, VoidCallback toggle) builder;

  @override
  State<AppMenu> createState() => _AppMenuState();
}

class _AppMenuState extends State<AppMenu> {
  final _menu = MenuController();
  bool _isOpen = false;

  void _setOpen(bool isOpen) {
    if (mounted) setState(() => _isOpen = isOpen);
  }

  // A menu is not a route, so without this the back gesture would leave the screen behind it.
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_isOpen,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _menu.close();
    },
    child: MenuAnchor(
      controller: _menu,
      alignmentOffset: _offset,
      onOpen: () => _setOpen(true),
      onClose: () => _setOpen(false),
      menuChildren: [
        for (final (index, entry) in widget.entries.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : 4),
            child: MenuItemButton(
              onPressed: entry.onSelected,
              style: entry.isSelected
                  ? const ButtonStyle(backgroundColor: WidgetStatePropertyAll(AppColors.raised))
                  : null,
              trailingIcon: entry.isSelected
                  ? const AppIcon(AppIcons.check, semanticLabel: 'Selected')
                  : null,
              child: Text(entry.label),
            ),
          ),
      ],
      builder: (context, menu, _) => widget.builder(context, () => menu.isOpen ? menu.close() : menu.open()),
    ),
  );
}

class MoreMenu extends StatelessWidget {
  const MoreMenu({required this.tooltip, required this.entries, super.key});

  final String tooltip;
  final List<(String label, VoidCallback onSelected)> entries;

  @override
  Widget build(BuildContext context) => AppMenu(
    entries: [
      for (final (label, onSelected) in entries) (label: label, isSelected: false, onSelected: onSelected),
    ],
    builder: (_, toggle) =>
        IconButton(tooltip: tooltip, onPressed: toggle, icon: const AppIcon(AppIcons.more)),
  );
}
