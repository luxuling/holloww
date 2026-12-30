import 'package:material_ui/material_ui.dart';

import '../services/library_service.dart';
import 'app_sheet.dart';
import 'form_panel.dart';
import 'labeled_field.dart';

const _maxNameLength = 50;

Future<void> showNewCategory(BuildContext context, {required Future<void> Function(String name) onCreate}) =>
    showAppSheet<void>(
      context,
      builder: (_) => _NameSheet(title: 'New category', submitLabel: 'Add', onSubmit: onCreate),
    );

Future<void> showRenameCategory(
  BuildContext context, {
  required LibraryService library,
  required String name,
  required ValueChanged<String> onRenamed,
}) => showAppSheet<void>(
  context,
  builder: (_) => _NameSheet(
    title: 'Rename category',
    submitLabel: 'Rename',
    initialName: name,
    onSubmit: (newName) async {
      await library.renameCategory(name, newName);
      onRenamed(newName);
    },
  ),
);

Future<void> showDeleteCategory(
  BuildContext context, {
  required LibraryService library,
  required String name,
}) async {
  final confirmed = await showConfirm(
    context,
    title: 'Delete "$name"?',
    message: 'Its manga stay in your library.',
    confirmLabel: 'Delete category',
  );
  if (confirmed) await library.deleteCategory(name);
}

class _NameSheet extends StatefulWidget {
  const _NameSheet({
    required this.title,
    required this.submitLabel,
    required this.onSubmit,
    this.initialName = '',
  });

  final String title;
  final String submitLabel;
  final String initialName;
  final Future<void> Function(String name) onSubmit;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late final _name = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await widget.onSubmit(_name.text.trim());
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => SheetPanel(
    title: widget.title,
    children: [
      FormPanel(
        submitLabel: widget.submitLabel,
        onSubmit: _save,
        fields: (submit) => [
          LabeledField(
            label: 'Name',
            child: TextFormField(
              controller: _name,
              autofocus: true,
              maxLength: _maxNameLength,
              onEditingComplete: () {},
              onFieldSubmitted: (_) => submit(),
              validator: (value) => (value ?? '').trim().isEmpty ? 'Enter a name' : null,
              decoration: const InputDecoration(hintText: 'Name of the category', counterText: ''),
            ),
          ),
        ],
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
