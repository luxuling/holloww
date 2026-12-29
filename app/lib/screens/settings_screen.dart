import 'package:material_ui/material_ui.dart';

import '../services/session_controller.dart';
import '../utils/error_message.dart';
import '../widgets/form_panel.dart';
import '../widgets/password_field.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({required this.session, required this.account, super.key});

  final SessionController session;
  final SignedIn account;

  Future<void> _signOut(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final unsynced = await account.library.countUnsynced();
    if (!context.mounted) return;

    if (unsynced > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => _SignOutDialog(unsynced: unsynced),
      );
      if (confirmed != true) return;
    }

    try {
      await session.signOut();
    } on Object catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(error))));
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      ListTile(
        leading: const Icon(Icons.person_outline),
        title: Text(account.email),
        subtitle: const Text('Signed in'),
      ),
      ListTile(
        leading: const Icon(Icons.logout),
        title: const Text('Sign out'),
        onTap: () => _signOut(context),
      ),
      ListTile(
        leading: const Icon(Icons.delete_outline),
        title: const Text('Delete account'),
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => _DeleteAccountDialog(session: session, email: account.email),
        ),
      ),
    ],
  );
}

class _SignOutDialog extends StatelessWidget {
  const _SignOutDialog({required this.unsynced});

  final int unsynced;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Sign out before syncing?'),
    content: Text(
      '${unsynced == 1 ? '1 change has' : '$unsynced changes have'} not synced yet. '
      'They stay on this device and sync when you sign in again.',
    ),
    actions: [
      TextButton(
        autofocus: true,
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
      TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign out')),
    ],
  );
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.session, required this.email});

  final SessionController session;
  final String email;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    await widget.session.deleteAccount(_password.text);
    if (navigator.canPop()) navigator.pop();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Delete your account?'),
    scrollable: true,
    content: SizedBox(
      width: 400,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This deletes ${widget.email} with its library and history on every device. It cannot be undone.',
          ),
          const SizedBox(height: 24),
          FormPanel(
            submitLabel: 'Delete account',
            onSubmit: _delete,
            fields: (submit) => [PasswordField(controller: _password, onSubmitted: submit, autofocus: true)],
            actions: ({required enabled, required run}) => [
              const SizedBox(height: 8),
              TextButton(
                onPressed: enabled ? () => Navigator.pop(context) : null,
                child: const Text('Cancel'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
