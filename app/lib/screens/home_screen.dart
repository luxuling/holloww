import 'package:material_ui/material_ui.dart';

import '../services/library_service.dart';
import '../services/session_controller.dart';
import '../services/update_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_text.dart';
import '../widgets/app_navigation.dart';
import '../widgets/app_sheet.dart';
import '../widgets/pattern_art.dart';
import '../widgets/update_banner.dart';
import 'browse_screen.dart';
import 'continue_screen.dart';
import 'history_screen.dart';
import 'library_screen.dart';
import 'manga_screen.dart';
import 'settings_screen.dart';

typedef _Section = ({
  Destination destination,
  Widget screen,
  Widget Function({required bool isWide}) background,
});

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
      background: _gridPattern,
      screen: LibraryScreen(library: widget.account.library, onOpen: _open),
    ),
    (
      destination: (label: 'History', icon: AppIcons.history, selectedIcon: AppIcons.historyFilled),
      background: _gridPattern,
      screen: HistoryScreen(library: widget.account.library, onOpen: _open, onContinue: _continue),
    ),
    (
      destination: (label: 'Browse', icon: AppIcons.browse, selectedIcon: AppIcons.browseFilled),
      background: _squaresPattern,
      screen: BrowseScreen(content: widget.session.content, onOpen: _open),
    ),
    (
      destination: (label: 'Settings', icon: AppIcons.settings, selectedIcon: AppIcons.settingsFilled),
      background: _starPattern,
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
    final isWide = MediaQuery.sizeOf(context).width >= wideLayoutWidth;
    final destinations = [for (final section in _sections) section.destination];

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          Positioned(top: 0, left: 0, right: 0, child: _sections[_selected].background(isWide: isWide)),
          if (isWide)
            SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Sidebar(destinations: destinations, selected: _selected, onSelected: _select),
                  Expanded(child: _buildSection(isWide: true)),
                  const SizedBox(width: 8),
                ],
              ),
            )
          else
            SafeArea(bottom: false, child: _buildSection(isWide: false)),
          if (!isWide) const Positioned(left: 0, right: 0, bottom: 0, child: _NavigationFade()),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : FloatingNavigation(destinations: destinations, selected: _selected, onSelected: _select),
    );
  }

  Widget _buildSection({required bool isWide}) {
    final updates = widget.updates;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: isWide
              ? const EdgeInsets.fromLTRB(16, 24, 16, 20)
              : const EdgeInsets.fromLTRB(20, 20, 20, 18),
          child: Semantics(
            header: true,
            child: Text(
              _sections[_selected].destination.label,
              style: AppText.h1.copyWith(color: AppColors.white),
            ),
          ),
        ),
        if (updates != null) UpdateBanner(updates: updates),
        Expanded(
          child: IndexedStack(
            key: _bodyKey,
            index: _selected,
            children: [
              for (final (index, section) in _sections.indexed)
                _opened.contains(index) ? section.screen : const SizedBox.shrink(),
            ],
          ),
        ),
      ],
    );
  }
}

Widget _gridPattern({required bool isWide}) =>
    const HeaderPattern(Pattern.grid, width: 313, top: -180, right: -84, opacity: 0.34);

Widget _squaresPattern({required bool isWide}) => HeaderPattern(
  Pattern.squares,
  width: 265,
  top: -48,
  right: -36,
  opacity: 0.3,
  fadeStart: isWide ? 10 : 110,
);

Widget _starPattern({required bool isWide}) =>
    const HeaderPattern(Pattern.star, width: 265, top: -52, right: -51, opacity: 0.26);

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
