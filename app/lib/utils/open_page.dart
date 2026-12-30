import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

// Shows the address when no browser opens, so it can still be typed in.
Future<void> openPage(BuildContext context, Uri page) async {
  final messenger = ScaffoldMessenger.of(context);
  if (await _launch(page)) return;

  messenger.showSnackBar(SnackBar(content: Text("Can't open the browser. Go to $page")));
}

Future<bool> _launch(Uri page) async {
  try {
    return await launchUrl(page, mode: LaunchMode.externalApplication);
  } on Exception {
    return false;
  }
}
