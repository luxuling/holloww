import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/update_service.dart';

class UpdateBanner extends StatelessWidget {
  const UpdateBanner({required this.updates, super.key});

  final UpdateService updates;

  Future<void> _openRelease(BuildContext context, String version) async {
    final messenger = ScaffoldMessenger.of(context);
    final page = UpdateService.releasePage(version);
    if (await _launch(page)) return;

    messenger.showSnackBar(SnackBar(content: Text("Can't open the browser. Go to $page")));
  }

  Future<bool> _launch(Uri page) async {
    try {
      return await launchUrl(page, mode: LaunchMode.externalApplication);
    } on PlatformException {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: updates,
    builder: (context, version, _) => version == null
        ? const SizedBox.shrink()
        : MaterialBanner(
            leading: const Icon(Icons.system_update_alt),
            content: Text('holloww $version is available'),
            actions: [
              TextButton(onPressed: updates.dismiss, child: const Text('Not now')),
              TextButton(onPressed: () => _openRelease(context, version), child: const Text('View release')),
            ],
          ),
  );
}
