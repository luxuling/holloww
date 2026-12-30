import 'package:material_ui/material_ui.dart';

import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'services/session_controller.dart';
import 'services/update_service.dart';
import 'theme/app_theme.dart';
import 'utils/error_message.dart';
import 'widgets/message_view.dart';
import 'widgets/pattern_art.dart';

class HollowwApp extends StatelessWidget {
  const HollowwApp({required this.session, this.updates, super.key});

  final SessionController session;
  final UpdateService? updates;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: session,
    builder: (context, state, _) => MaterialApp(
      // Another account starts with fresh routes, so no page or dialog of the previous one stays open.
      key: ValueKey(state is SignedIn ? state.userId : null),
      title: 'holloww',
      theme: buildTheme(),
      builder: (context, child) => AnnotatedRegion(value: systemBars, child: child!),
      home: switch (state) {
        SessionLoading() => const Scaffold(body: Center(child: CircularProgressIndicator())),
        SessionUnavailable(:final error) => Scaffold(
          body: MessageView(
            pattern: Pattern.star,
            title: "Can't sign you in",
            message: describeError(error),
            action: FilledButton(onPressed: session.restore, child: const Text('Try again')),
          ),
        ),
        SignedOut(:final expiredEmail) => AuthScreen(session: session, expiredEmail: expiredEmail),
        SignedIn() => HomeScreen(session: session, account: state, updates: updates),
      },
    ),
  );
}
