import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'pattern_art.dart';

class MessageView extends StatelessWidget {
  const MessageView({required this.title, required this.message, this.pattern, this.action, super.key});

  final Pattern? pattern;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24) + EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (pattern case final pattern?) ...[
              PatternArt(pattern, width: pattern == Pattern.star ? 217 : 195, opacity: 0.5),
              const SizedBox(height: 40),
            ],
            Text(
              title,
              style: AppText.title.copyWith(color: AppColors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppText.body.copyWith(color: AppColors.textSoft),
              textAlign: TextAlign.center,
            ),
            if (action case final action?) ...[
              const SizedBox(height: 24),
              ConstrainedBox(constraints: const BoxConstraints(minWidth: 184), child: action),
            ],
          ],
        ),
      ),
    ),
  );
}
