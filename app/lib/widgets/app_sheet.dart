import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

const wideLayoutWidth = 600.0;

const _shape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(36)));

// A sheet at the bottom on phones and a dialog in the middle of wide windows.
Future<T?> showAppSheet<T>(BuildContext context, {required WidgetBuilder builder}) {
  if (MediaQuery.sizeOf(context).width >= wideLayoutWidth) {
    return showDialog<T>(
      context: context,
      barrierColor: AppColors.scrim,
      builder: (context) => Dialog(
        backgroundColor: AppColors.card,
        shape: _shape,
        clipBehavior: Clip.antiAlias,
        child: SizedBox(width: 396, child: builder(context)),
      ),
    );
  }

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: AppColors.scrim,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.all(8),
        child: Material(
          color: AppColors.card,
          shape: _shape,
          clipBehavior: Clip.antiAlias,
          child: builder(context),
        ),
      ),
    ),
  );
}

class SheetPanel extends StatelessWidget {
  const SheetPanel({required this.title, required this.children, this.message, super.key});

  final String title;
  final String? message;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Semantics(
    scopesRoute: true,
    namesRoute: true,
    explicitChildNodes: true,
    label: title,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: AppText.title.copyWith(color: AppColors.white)),
          ),
          if (message case final message?) ...[
            const SizedBox(height: 10),
            Text(message, style: AppText.body.copyWith(color: AppColors.textSoft)),
          ],
          const SizedBox(height: 32),
          ...children,
        ],
      ),
    ),
  );
}

Future<bool> showConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final confirmed = await showAppSheet<bool>(
    context,
    builder: (context) => SheetPanel(
      title: title,
      message: message,
      children: [
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: () => Navigator.pop(context, true), child: Text(confirmLabel)),
      ],
    ),
  );

  return confirmed ?? false;
}
