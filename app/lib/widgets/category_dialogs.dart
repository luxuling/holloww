import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';
import '../services/library_service.dart';
import 'form_panel.dart';

const _maxNameLength = 50;

Future<void> showCategoryPicker(
  BuildContext context, {
  required LibraryService library,
  required LibraryEntry entry,
}) async {
  final existing = await library.getCategories();
  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    builder: (_) => _CategoryPicker(library: library, entry: entry, existing: existing),
  );
}

Future<void> showRenameCategory(
  BuildContext context, {
  required LibraryService library,
  required String name,
  required ValueChanged<String> onRenamed,
}) => showDialog<void>(
  context: context,
  builder: (_) => _RenameDialog(library: library, name: name, onRenamed: onRenamed),
);

Future<void> showDeleteCategory(
  BuildContext context, {
  required LibraryService library,
  required String name,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Delete "$name"?'),
      content: const Text('Its manga stay in your library.'),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete category')),
      ],
    ),
  );
  if (confirmed == true) await library.deleteCategory(name);
}

class _NameField extends StatelessWidget {
  const _NameField({
    required this.controller,
    required this.label,
    required this.onSubmitted,
    this.isRequired = true,
  });

  final TextEditingController controller;
  final String label;
  final VoidCallback onSubmitted;
  final bool isRequired;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    autofocus: isRequired,
    maxLength: _maxNameLength,
    onEditingComplete: () {},
    onFieldSubmitted: (_) => onSubmitted(),
    validator: (value) => isRequired && (value ?? '').trim().isEmpty ? 'Enter a name' : null,
    decoration: InputDecoration(labelText: label, counterText: '', border: const OutlineInputBorder()),
  );
}

class _CategoryPicker extends StatefulWidget {
  const _CategoryPicker({required this.library, required this.entry, required this.existing});

  final LibraryService library;
  final LibraryEntry entry;
  final List<String> existing;

  @override
  State<_CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends State<_CategoryPicker> {
  final _name = TextEditingController();
  late final _options = [...widget.existing];
  late final _selected = {...widget.entry.categories};

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _addTyped() {
    final name = _name.text.trim();
    if (name.isEmpty) return;

    setState(() {
      final known = _options.where((option) => option.toLowerCase() == name.toLowerCase()).firstOrNull;
      if (known == null) _options.add(name);
      _selected.add(known ?? name);
      _name.clear();
    });
  }

  Future<void> _save() async {
    _addTyped();
    await widget.library.setCategories(widget.entry.info, _selected.toList()..sort());
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Categories'),
    scrollable: true,
    content: SizedBox(
      width: 400,
      child: FormPanel(
        submitLabel: 'Save',
        onSubmit: _save,
        fields: (_) => [
          if (_options.isNotEmpty)
            Column(
              children: [
                for (final option in _options)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(option),
                    value: _selected.contains(option),
                    onChanged: (checked) =>
                        setState(() => checked! ? _selected.add(option) : _selected.remove(option)),
                  ),
              ],
            ),
          Row(
            children: [
              Expanded(
                child: _NameField(
                  controller: _name,
                  label: 'New category',
                  onSubmitted: _addTyped,
                  isRequired: false,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(tooltip: 'Add category', onPressed: _addTyped, icon: const Icon(Icons.add)),
            ],
          ),
        ],
        actions: ({required enabled, required run}) => [
          const SizedBox(height: 8),
          TextButton(onPressed: enabled ? () => Navigator.pop(context) : null, child: const Text('Cancel')),
        ],
      ),
    ),
  );
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.library, required this.name, required this.onRenamed});

  final LibraryService library;
  final String name;
  final ValueChanged<String> onRenamed;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    await widget.library.renameCategory(widget.name, name);
    widget.onRenamed(name);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Rename category'),
    scrollable: true,
    content: SizedBox(
      width: 400,
      child: FormPanel(
        submitLabel: 'Rename',
        onSubmit: _save,
        fields: (submit) => [_NameField(controller: _name, label: 'Name', onSubmitted: submit)],
        actions: ({required enabled, required run}) => [
          const SizedBox(height: 8),
          TextButton(onPressed: enabled ? () => Navigator.pop(context) : null, child: const Text('Cancel')),
        ],
      ),
    ),
  );
}
