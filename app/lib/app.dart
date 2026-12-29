import 'package:material_ui/material_ui.dart';

import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'services/session_controller.dart';
import 'theme/app_theme.dart';
import 'utils/error_message.dart';
import 'widgets/message_view.dart';

class HollowwApp extends StatelessWidget {
  const HollowwApp({required this.session, super.key});

  final SessionController session;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'holloww',
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    home: ValueListenableBuilder(
      valueListenable: session,
      builder: (context, state, _) => switch (state) {
        SessionLoading() => const Scaffold(body: Center(child: CircularProgressIndicator())),
        SessionUnavailable(:final error) => Scaffold(
          body: MessageView(
            icon: Icons.lock_outline,
            title: "Can't sign you in",
            message: describeError(error),
            action: FilledButton(onPressed: session.restore, child: const Text('Try again')),
          ),
        ),
        SignedOut(:final expiredEmail) => AuthScreen(session: session, expiredEmail: expiredEmail),
        SignedIn(:final userId) && final account => HomeScreen(
          key: ValueKey(userId),
          session: session,
          account: account,
        ),
      },
    ),
  );
}
