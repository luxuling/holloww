import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'services/library_service.dart';
import 'theme/app_theme.dart';

class HollowwApp extends StatelessWidget {
  const HollowwApp({required this.library, super.key});

  final LibraryService library;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'holloww',
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    home: HomeScreen(library: library),
  );
}
