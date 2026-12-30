import 'package:material_ui/material_ui.dart';

import '../utils/error_message.dart';
import 'message_view.dart';
import 'pattern_art.dart';

class LoadError extends StatelessWidget {
  const LoadError({required this.error, required this.onRetry, this.showArt = true, super.key});

  final Object error;
  final VoidCallback onRetry;
  final bool showArt;

  @override
  Widget build(BuildContext context) => MessageView(
    pattern: showArt ? Pattern.star : null,
    title: "Couldn't load this",
    message: describeError(error),
    action: FilledButton(onPressed: onRetry, child: const Text('Try again')),
  );
}
