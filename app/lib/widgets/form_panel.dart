import 'package:material_ui/material_ui.dart';

import '../utils/error_message.dart';

typedef Submit = Future<void> Function();

class FormPanel extends StatefulWidget {
  const FormPanel({
    required this.submitLabel,
    required this.onSubmit,
    required this.fields,
    this.actions,
    super.key,
  });

  final String submitLabel;
  final Submit onSubmit;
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
                child: Text(error, style: TextStyle(color: colors.error)),
              ),
              const SizedBox(height: 16),
            ],
            FilledButton(
              onPressed: _pending ? null : _submit,
              child: _pending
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
