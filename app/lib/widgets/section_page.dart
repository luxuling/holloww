import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'app_sheet.dart';
import 'pattern_art.dart';

bool isWideLayout(BuildContext context) => MediaQuery.sizeOf(context).width >= wideLayoutWidth;

// One of the four main sections, with its pattern reaching under the status bar.
class SectionPage extends StatelessWidget {
  const SectionPage({required this.child, this.background, super.key});

  final HeaderPattern? background;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (background case final background?) Positioned(top: 0, left: 0, right: 0, child: background),
      Padding(
        padding: EdgeInsets.only(right: isWideLayout(context) ? 8 : 0),
        child: SafeArea(bottom: false, child: child),
      ),
    ],
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: isWideLayout(context)
        ? const EdgeInsets.fromLTRB(16, 24, 16, 20)
        : const EdgeInsets.fromLTRB(20, 20, 20, 18),
    child: Semantics(
      header: true,
      child: Text(text, style: AppText.h1.copyWith(color: AppColors.white)),
    ),
  );
}
