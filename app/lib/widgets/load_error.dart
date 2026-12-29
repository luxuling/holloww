import 'package:material_ui/material_ui.dart';

import '../utils/error_message.dart';
import 'message_view.dart';

class LoadError extends StatelessWidget {
  const LoadError({required this.error, required this.onRetry, super.key});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => MessageView(
    icon: Icons.cloud_off_outlined,
    title: "Couldn't load this",
    message: describeError(error),
    action: FilledButton.tonal(onPressed: onRetry, child: const Text('Try again')),
  );
}
