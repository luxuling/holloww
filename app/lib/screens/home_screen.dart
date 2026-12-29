import 'package:material_ui/material_ui.dart';

import '../services/session_controller.dart';
import '../widgets/message_view.dart';
import 'history_screen.dart';
import 'library_screen.dart';
import 'settings_screen.dart';

const _wideLayoutWidth = 600.0;

typedef _Destination = ({String label, IconData icon, IconData selectedIcon, Widget screen});

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.session, required this.account, super.key});

  final SessionController session;
  final SignedIn account;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _bodyKey = GlobalKey();
  int _selected = 0;

  late final List<_Destination> _destinations = [
    (
      label: 'Library',
      icon: Icons.collections_bookmark_outlined,
      selectedIcon: Icons.collections_bookmark,
      screen: LibraryScreen(library: widget.account.library),
    ),
    (
      label: 'History',
      icon: Icons.history,
      selectedIcon: Icons.history,
      screen: HistoryScreen(library: widget.account.library),
    ),
    (
      label: 'Browse',
      icon: Icons.explore_outlined,
      selectedIcon: Icons.explore,
      screen: const MessageView(
        icon: Icons.explore_outlined,
        title: 'No sources yet',
        message: 'Browsing Komiku, Kiryuu and Shinigami is not available in this version.',
      ),
    ),
    (
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      screen: SettingsScreen(session: widget.session, account: widget.account),
    ),
  ];

  void _select(int index) => setState(() => _selected = index);

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= _wideLayoutWidth;
    final body = IndexedStack(
      key: _bodyKey,
      index: _selected,
      children: [for (final destination in _destinations) destination.screen],
    );

    return Scaffold(
      appBar: AppBar(title: Text(_destinations[_selected].label)),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selected,
                  onDestinationSelected: _select,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final destination in _destinations)
                      NavigationRailDestination(
                        icon: Icon(destination.icon),
                        selectedIcon: Icon(destination.selectedIcon),
                        label: Text(destination.label),
                      ),
                  ],
                ),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selected,
              onDestinationSelected: _select,
              destinations: [
                for (final destination in _destinations)
                  NavigationDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selectedIcon),
                    label: destination.label,
                  ),
              ],
            ),
    );
  }
}
