import 'package:material_ui/material_ui.dart';

import '../services/session_controller.dart';
import '../services/sync_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_text.dart';
import '../utils/error_message.dart';
import '../utils/open_page.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_sheet.dart';
import '../widgets/form_panel.dart';
import '../widgets/password_field.dart';
import '../widgets/pattern_art.dart';
import '../widgets/section_page.dart';

// Long enough to send what is left, short enough not to hold up someone without a connection.
const _signOutSyncTime = Duration(seconds: 5);
const _twoColumnWidth = 720.0;

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({required this.session, required this.account, required this.version, super.key});

  final SessionController session;
  final SignedIn account;
  // Empty in builds that are not releases.
  final String version;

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
    child: LayoutBuilder(
      builder: (context, constraints) => ListView(
        children: [
          const SectionTitle('Settings'),
          Padding(
            padding: EdgeInsets.fromLTRB(16, isWideLayout(context) ? 8 : 18, 16, 16),
            child: constraints.maxWidth >= _twoColumnWidth
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 16,
                    children: [
                      Expanded(child: _buildAccount()),
                      Expanded(child: _buildLinks(context)),
                    ],
                  )
                : Column(spacing: 12, children: [_buildAccount(), _buildLinks(context)]),
          ),
          if (version.isNotEmpty)
            Text(
              'holloww $version',
              textAlign: TextAlign.center,
              style: AppText.label.copyWith(color: AppColors.textSoft),
            ),
        ],
      ),
    ),
  );

  Widget _buildAccount() => Column(
    spacing: 12,
    children: [
      _Card(
        padding: const EdgeInsets.all(16),
        child: Row(
          spacing: 14,
          children: [
            const _RoundIcon(icon: AppIcons.user, size: 56, color: AppColors.raised),
            Expanded(
              child: _Words(title: account.email, subtitle: 'Signed in'),
            ),
          ],
        ),
      ),
      _SyncCard(sync: account.sync),
    ],
  );

  Widget _buildLinks(BuildContext context) => _Card(
    padding: const EdgeInsets.all(8),
    child: Column(
      spacing: 6,
      children: [
        _LinkRow(
          icon: AppIcons.shield,
          title: 'Privacy, terms and contact',
          subtitle: '$policyAddress/privacy',
          onTap: () => openPage(context, Uri.https(policyAddress, 'privacy')),
        ),
        _LinkRow(icon: AppIcons.signOut, title: 'Sign out', onTap: () => _signOut(context)),
        _LinkRow(
          icon: AppIcons.trash,
          title: 'Delete account',
          onTap: () => showAppSheet<void>(
            context,
            builder: (context) => _DeleteAccountDialog(session: session, email: account.email),
          ),
        ),
      ],
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(28)),
    child: child,
  );
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.size, required this.color, this.foreground});

  final List<IconPath> icon;
  final double size;
  final Color color;
  final Color? foreground;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: AppIcon(icon, size: 24, color: foreground ?? AppColors.text),
  );
}

class _Words extends StatelessWidget {
  const _Words({required this.title, this.subtitle, this.subtitleStyle = AppText.body});

  final String title;
  final String? subtitle;
  final TextStyle subtitleStyle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 3,
    children: [
      Text(title, style: AppText.row.copyWith(color: AppColors.text)),
      if (subtitle case final subtitle?)
        Text(subtitle, style: subtitleStyle.copyWith(color: AppColors.textSoft)),
    ],
  );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.icon, required this.title, required this.onTap, this.subtitle});

  final List<IconPath> icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.well,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(6, subtitle == null ? 6 : 10, 12, subtitle == null ? 6 : 10),
        child: Row(
          children: [
            _RoundIcon(icon: icon, size: 48, color: Colors.transparent),
            const SizedBox(width: 12),
            Expanded(
              child: _Words(title: title, subtitle: subtitle, subtitleStyle: AppText.chip),
            ),
            const SizedBox(width: 12),
            const AppIcon(AppIcons.arrowRight, size: 20, color: AppColors.textSoft),
          ],
        ),
      ),
    ),
  );
}

class _SyncCard extends StatelessWidget {
  const _SyncCard({required this.sync});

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

      return _Card(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 20,
          children: [
            Row(
              spacing: 14,
              children: [
                _RoundIcon(
                  icon: AppIcons.sync,
                  size: 48,
                  color: AppColors.well,
                  foreground: sync.error == null ? null : AppColors.error,
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: _Words(title: 'Library and history', subtitle: status),
                  ),
                ),
              ],
            ),
            FilledButton(onPressed: sync.isSyncing ? null : sync.syncNow, child: const Text('Sync now')),
          ],
        ),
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
        submitIcon: const AppIcon(AppIcons.trash, size: 20),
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
