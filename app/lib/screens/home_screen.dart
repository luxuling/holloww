import 'package:material_ui/material_ui.dart';

import '../services/library_service.dart';
import '../services/session_controller.dart';
import '../services/update_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/app_navigation.dart';
import '../widgets/app_sheet.dart';
import '../widgets/update_banner.dart';
import 'browse_screen.dart';
import 'continue_screen.dart';
import 'history_screen.dart';
import 'library_screen.dart';
import 'manga_screen.dart';
import 'settings_screen.dart';

typedef _Section = ({Destination destination, Widget screen});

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

  late final List<_Section> _sections = [
    (
      destination: (label: 'Library', icon: AppIcons.library, selectedIcon: AppIcons.libraryFilled),
      screen: LibraryScreen(
        library: widget.account.library,
        onOpen: _open,
        onContinue: _continue,
        onBrowse: () => _select(2),
      ),
    ),
    (
      destination: (label: 'History', icon: AppIcons.history, selectedIcon: AppIcons.historyFilled),
      screen: HistoryScreen(library: widget.account.library, onOpen: _open, onContinue: _continue),
    ),
    (
      destination: (label: 'Browse', icon: AppIcons.browse, selectedIcon: AppIcons.browseFilled),
      screen: BrowseScreen(content: widget.session.content, onOpen: _open),
    ),
    (
      destination: (label: 'Settings', icon: AppIcons.settings, selectedIcon: AppIcons.settingsFilled),
      screen: SettingsScreen(
        session: widget.session,
        account: widget.account,
        version: widget.updates?.currentVersion ?? '',
      ),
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
    final isWide = MediaQuery.sizeOf(context).width >= wideLayoutWidth;
    final destinations = [for (final section in _sections) section.destination];

    return Scaffold(
      extendBody: true,
      body: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SafeArea(
                  right: false,
                  child: Sidebar(destinations: destinations, selected: _selected, onSelected: _select),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(child: _buildSections()),
                      _buildUpdateBanner(),
                    ],
                  ),
                ),
              ],
            )
          : Stack(
              children: [
                Positioned.fill(child: _buildSections()),
                const Positioned(left: 0, right: 0, bottom: 0, child: _NavigationFade()),
              ],
            ),
      bottomNavigationBar: isWide
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildUpdateBanner(),
                FloatingNavigation(destinations: destinations, selected: _selected, onSelected: _select),
              ],
            ),
    );
  }

  Widget _buildUpdateBanner() => switch (widget.updates) {
    final updates? => UpdateBanner(updates: updates),
    null => const SizedBox.shrink(),
  };

  Widget _buildSections() => IndexedStack(
    key: _bodyKey,
    index: _selected,
    sizing: StackFit.expand,
    children: [
      for (final (index, section) in _sections.indexed)
        _opened.contains(index) ? section.screen : const SizedBox.shrink(),
    ],
  );
}

class _NavigationFade extends StatelessWidget {
  const _NavigationFade();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      height: 120 + MediaQuery.viewPaddingOf(context).bottom,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.background.withValues(alpha: 0), AppColors.background.withValues(alpha: 0.95)],
          stops: const [0, 0.7],
        ),
      ),
    ),
  );
}
