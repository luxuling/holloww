import 'package:material_ui/material_ui.dart';

import '../services/library_service.dart';
import '../services/session_controller.dart';
import '../services/update_service.dart';
import '../widgets/update_banner.dart';
import 'browse_screen.dart';
import 'continue_screen.dart';
import 'history_screen.dart';
import 'library_screen.dart';
import 'manga_screen.dart';
import 'settings_screen.dart';

const _wideLayoutWidth = 600.0;

typedef _Destination = ({String label, IconData icon, IconData selectedIcon, Widget screen});

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.session, required this.account, this.updates, super.key});

  final SessionController session;
  final SignedIn account;
  final UpdateService? updates;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _bodyKey = GlobalKey();
  final _opened = {0};
  int _selected = 0;

  late final List<_Destination> _destinations = [
    (
      label: 'Library',
      icon: Icons.collections_bookmark_outlined,
      selectedIcon: Icons.collections_bookmark,
      screen: LibraryScreen(library: widget.account.library, onOpen: _open),
    ),
    (
      label: 'History',
      icon: Icons.history,
      selectedIcon: Icons.history,
      screen: HistoryScreen(library: widget.account.library, onOpen: _open, onContinue: _continue),
    ),
    (
      label: 'Browse',
      icon: Icons.explore_outlined,
      selectedIcon: Icons.explore,
      screen: BrowseScreen(content: widget.session.content, onOpen: _open),
    ),
    (
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      screen: SettingsScreen(session: widget.session, account: widget.account),
    ),
  ];

  @override
  void initState() {
    super.initState();
    widget.account.sync.start();
    widget.updates?.check();
  }

  @override
  void dispose() {
    widget.account.sync.stop();
    super.dispose();
  }

  void _select(int index) => setState(() {
    _selected = index;
    _opened.add(index);
  });

  void _open(MangaInfo manga) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          MangaScreen(manga: manga, content: widget.session.content, library: widget.account.library),
    ),
  );

  void _continue(MangaInfo manga) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          ContinueScreen(manga: manga, content: widget.session.content, library: widget.account.library),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= _wideLayoutWidth;
    final updates = widget.updates;
    final sections = IndexedStack(
      key: _bodyKey,
      index: _selected,
      children: [
        for (final (index, destination) in _destinations.indexed)
          _opened.contains(index) ? destination.screen : const SizedBox.shrink(),
      ],
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (updates != null) UpdateBanner(updates: updates),
        Expanded(child: sections),
      ],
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
