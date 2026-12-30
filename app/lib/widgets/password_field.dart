import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import 'app_icon.dart';
import 'labeled_field.dart';

const minPasswordLength = 8;

String? validateNewPassword(String? value) =>
    (value ?? '').length < minPasswordLength ? 'Use at least $minPasswordLength characters' : null;

String? validateCurrentPassword(String? value) => (value ?? '').isEmpty ? 'Enter your password' : null;

// The default gives up focus on submit, so a typo could not be corrected without selecting the field again.
void keepFocus() {}

class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    required this.onSubmitted,
    this.label = 'Password',
    this.isNew = false,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController controller;
  final VoidCallback onSubmitted;
  final String label;
  final bool isNew;
  final bool autofocus;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) => LabeledField(
    label: widget.label,
    child: TextFormField(
      controller: widget.controller,
      obscureText: !_visible,
      autofocus: widget.autofocus,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [widget.isNew ? AutofillHints.newPassword : AutofillHints.password],
      textInputAction: TextInputAction.done,
      onEditingComplete: keepFocus,
      onFieldSubmitted: (_) => widget.onSubmitted(),
      validator: widget.isNew ? validateNewPassword : validateCurrentPassword,
      decoration: InputDecoration(
        hintText: widget.isNew ? 'Choose a password' : 'Your password',
        suffixIcon: Padding(
          padding: const EdgeInsets.only(right: 4),
          child: IconButton(
            tooltip: _visible ? 'Hide password' : 'Show password',
            isSelected: _visible,
            icon: const AppIcon(AppIcons.eye, size: 22),
            selectedIcon: const AppIcon(AppIcons.eyeOff, size: 22),
            onPressed: () => setState(() => _visible = !_visible),
          ),
        ),
      ),
    ),
  );
}
