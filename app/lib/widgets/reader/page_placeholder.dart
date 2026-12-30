import 'package:material_ui/material_ui.dart';

import '../ascii_cover.dart';

const _background = Color(0xFF0A0A0A);

// Fills the space of a page that is still loading. It never decides how large that space is.
class PagePlaceholder extends StatelessWidget {
  const PagePlaceholder({required this.coverUrl, super.key});

  final String? coverUrl;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: ColoredBox(
      color: _background,
      child: coverUrl == null
          ? const Center(child: CircularProgressIndicator())
          : FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: AsciiCover(url: coverUrl, width: 412),
            ),
    ),
  );
}
