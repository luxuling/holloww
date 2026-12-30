import 'package:material_ui/material_ui.dart';

import '../services/session_controller.dart';
import '../services/sync_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../utils/error_message.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_sheet.dart';
import '../widgets/form_panel.dart';
import '../widgets/password_field.dart';
import '../widgets/pattern_art.dart';
import '../widgets/section_page.dart';

// Long enough to send what is left, short enough not to hold up someone without a connection.
const _signOutSyncTime = Duration(seconds: 5);

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({required this.session, required this.account, super.key});

  final SessionController session;
  final SignedIn account;

  Future<void> _signOut(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await account.sync.syncNow().timeout(_signOutSyncTime, onTimeout: () {});
    final unsynced = await account.library.countUnsynced();
    if (!context.mounted) return;

    if (unsynced > 0) {
      final confirmed = await showConfirm(
        context,
        title: 'Sign out before syncing?',
        message:
            '${unsynced == 1 ? '1 change has' : '$unsynced changes have'} not synced yet. '
            'They stay on this device and sync when you sign in again.',
        confirmLabel: 'Sign out',
      );
      if (!confirmed) return;
    }

    try {
      await session.signOut();
    } on Object catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(error))));
    }
  }

  @override
  Widget build(BuildContext context) => SectionPage(
    background: const HeaderPattern(Pattern.star, width: 265, top: -52, right: -51, opacity: 0.26),
    child: ListView(
      children: [
        const SectionTitle('Settings'),
        ListTile(
          leading: const AppIcon(AppIcons.user),
          title: Text(account.email),
          subtitle: const Text('Signed in'),
        ),
        _SyncTile(sync: account.sync),
        const ListTile(
          leading: AppIcon(AppIcons.shield),
          title: Text('Privacy, terms and contact'),
          subtitle: SelectableText('$policyAddress/privacy'),
        ),
        ListTile(
          leading: const AppIcon(AppIcons.signOut),
          title: const Text('Sign out'),
          onTap: () => _signOut(context),
        ),
        ListTile(
          leading: const AppIcon(AppIcons.trash),
          title: const Text('Delete account'),
          onTap: () => showAppSheet<void>(
            context,
            builder: (context) => _DeleteAccountDialog(session: session, email: account.email),
          ),
        ),
      ],
    ),
  );
}

class _SyncTile extends StatelessWidget {
  const _SyncTile({required this.sync});

  final SyncController sync;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: sync,
    builder: (context, _) {
      final last = sync.lastSyncedAt;
      final status = switch (sync.error) {
        _ when sync.isSyncing => 'Syncing',
        final error? => describeError(error),
        null when last != null => 'Last synced at ${TimeOfDay.fromDateTime(last).format(context)}',
        null => 'Not synced yet',
      };

      return ListTile(
        leading: AppIcon(AppIcons.sync, color: sync.error == null ? null : AppColors.error),
        title: const Text('Library and history'),
        subtitle: Text(status),
        trailing: TextButton(onPressed: sync.isSyncing ? null : sync.syncNow, child: const Text('Sync now')),
      );
    },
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

  Future<void> _delete() => widget.session.deleteAccount(_password.text);

  @override
  Widget build(BuildContext context) => SheetPanel(
    title: 'Delete your account?',
    message:
        'This deletes ${widget.email} with its library and history on every device. It cannot be undone.',
    children: [
      FormPanel(
        submitLabel: 'Delete account',
        onSubmit: _delete,
        fields: (submit) => [PasswordField(controller: _password, onSubmitted: submit, autofocus: true)],
        actions: ({required enabled, required run}) => [
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: enabled ? () => Navigator.pop(context) : null,
            child: const Text('Cancel'),
          ),
        ],
      ),
    ],
  );
}
