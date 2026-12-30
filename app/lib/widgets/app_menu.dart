import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'app_icon.dart';

// Menu buttons sit at the right edge, where a menu would otherwise touch the side of the screen.
const _offset = Offset(-144, 4);

typedef MenuEntry = ({String label, Widget? leading, bool isSelected, VoidCallback onSelected});
typedef MenuAction = (String label, VoidCallback onSelected);

class AppMenu extends StatefulWidget {
  const AppMenu({
    required this.entries,
    required this.builder,
    this.offset = _offset,
    this.itemWidth = 180,
    super.key,
  });

  final List<MenuEntry> entries;
  final Widget Function(BuildContext context, VoidCallback toggle) builder;
  final Offset offset;
  final double itemWidth;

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
      alignmentOffset: widget.offset,
      onOpen: () => _setOpen(true),
      onClose: () => _setOpen(false),
      menuChildren: [
        for (final (index, entry) in widget.entries.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : 4),
            child: MenuItemButton(
              onPressed: entry.onSelected,
              style: ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size(widget.itemWidth, 52)),
                backgroundColor: entry.isSelected ? const WidgetStatePropertyAll(AppColors.raised) : null,
              ),
              leadingIcon: entry.leading,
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
  final List<MenuAction> entries;

  @override
  Widget build(BuildContext context) => AppMenu(
    entries: _toEntries(entries),
    builder: (_, toggle) =>
        IconButton(tooltip: tooltip, onPressed: toggle, icon: const AppIcon(AppIcons.more)),
  );
}

List<MenuEntry> _toEntries(List<MenuAction> actions) => [
  for (final (label, onSelected) in actions)
    (label: label, leading: null, isSelected: false, onSelected: onSelected),
];

// Opens with a long press, a right click, or the menu key while the child has focus. Screen readers get the
// entries as actions of the child.
class ContextMenu extends StatelessWidget {
  const ContextMenu({required this.entries, required this.child, super.key});

  final List<MenuAction> entries;
  final Widget child;

  @override
  Widget build(BuildContext context) => AppMenu(
    entries: _toEntries(entries),
    offset: const Offset(0, 4),
    builder: (context, toggle) => CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.contextMenu): toggle,
        const SingleActivator(LogicalKeyboardKey.f10, shift: true): toggle,
      },
      child: Semantics(
        customSemanticsActions: {
          for (final (label, onSelected) in entries) CustomSemanticsAction(label: label): onSelected,
        },
        child: GestureDetector(
          excludeFromSemantics: true,
          onLongPress: () {
            Feedback.forLongPress(context);
            toggle();
          },
          onSecondaryTap: toggle,
          child: child,
        ),
      ),
    ),
  );
}
