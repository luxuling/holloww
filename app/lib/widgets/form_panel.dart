import 'package:material_ui/material_ui.dart';

import '../theme/app_text.dart';
import '../utils/error_message.dart';

typedef Submit = Future<void> Function();

class FormPanel extends StatefulWidget {
  const FormPanel({
    required this.submitLabel,
    required this.onSubmit,
    required this.fields,
    this.actions,
    this.submitIcon,
    this.isTall = false,
    super.key,
  });

  final String submitLabel;
  final Submit onSubmit;
  final Widget? submitIcon;
  // For a form that fills a screen, not a sheet.
  final bool isTall;
  final List<Widget> Function(VoidCallback submit) fields;
  final List<Widget> Function({required bool enabled, required ValueChanged<Submit> run})? actions;

  @override
  State<FormPanel> createState() => _FormPanelState();
}

class _FormPanelState extends State<FormPanel> {
  final _form = GlobalKey<FormState>();
  bool _pending = false;
  String? _error;

  Future<void> _run(Submit action) async {
    if (_pending) return;

    setState(() {
      _pending = true;
      _error = null;
    });

    try {
      await action();
    } on Object catch (error, stack) {
      debugPrint('$error\n$stack');
      if (mounted) setState(() => _error = describeError(error));
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  void _submit() {
    if (_form.currentState?.validate() ?? false) _run(widget.onSubmit);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final error = _error;

    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final field in widget.fields(_submit)) ...[field, const SizedBox(height: 16)],
            if (error != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(error, style: AppText.body.copyWith(color: colors.error)),
              ),
              const SizedBox(height: 16),
            ],
            if (widget.isTall) const SizedBox(height: 10),
            FilledButton.icon(
              style: widget.isTall
                  ? const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(64, 56)))
                  : null,
              onPressed: _pending ? null : _submit,
              icon: _pending ? null : widget.submitIcon,
              label: _pending
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, semanticsLabel: 'Working'),
                    )
                  : Text(widget.submitLabel),
            ),
            ...?widget.actions?.call(enabled: !_pending, run: _run),
          ],
        ),
      ),
    );
  }
}
