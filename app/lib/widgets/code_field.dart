import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'labeled_field.dart';
import 'password_field.dart';

const _digits = 6;
const _boxHeight = 64.0;

// Looks like six boxes, but is one field with invisible text over them. Separate fields would break pasting,
// autofill from messages, deleting, and screen readers.
class CodeField extends StatefulWidget {
  const CodeField({required this.controller, required this.onSubmitted, super.key});

  final TextEditingController controller;
  final VoidCallback onSubmitted;

  @override
  State<CodeField> createState() => _CodeFieldState();
}

class _CodeFieldState extends State<CodeField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LabeledField(
    label: 'Code',
    child: Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: _boxHeight,
          child: ExcludeSemantics(
            child: ListenableBuilder(
              listenable: Listenable.merge([widget.controller, _focus]),
              builder: (context, _) => _buildBoxes(widget.controller.text),
            ),
          ),
        ),
        _buildField(),
      ],
    ),
  );

  Widget _buildBoxes(String text) => Row(
    spacing: 8,
    children: [
      for (var index = 0; index < _digits; index++)
        Expanded(
          child: _Box(
            digit: index < text.length ? text[index] : '',
            isActive: _focus.hasFocus && index == text.length.clamp(0, _digits - 1),
          ),
        ),
    ],
  );

  Widget _buildField() => TextFormField(
    controller: widget.controller,
    focusNode: _focus,
    autofocus: true,
    keyboardType: TextInputType.number,
    autofillHints: const [AutofillHints.oneTimeCode],
    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(_digits)],
    textInputAction: TextInputAction.done,
    onEditingComplete: keepFocus,
    onFieldSubmitted: (_) => widget.onSubmitted(),
    validator: (value) =>
        RegExp('^\\d{$_digits}\$').hasMatch(value ?? '') ? null : 'Enter the 6 digits from the email',
    showCursor: false,
    style: const TextStyle(color: Colors.transparent, fontSize: 16, height: 1),
    decoration: const InputDecoration(
      filled: false,
      isCollapsed: true,
      constraints: BoxConstraints(minHeight: _boxHeight),
      contentPadding: EdgeInsets.symmetric(vertical: (_boxHeight - 16) / 2),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
    ),
  );
}

class _Box extends StatelessWidget {
  const _Box({required this.digit, required this.isActive});

  final String digit;
  final bool isActive;

  @override
  Widget build(BuildContext context) => Container(
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      border: isActive ? Border.all(color: AppColors.white, width: 1.6) : Border.all(color: AppColors.line),
    ),
    child: Text(
      digit,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6),
      style: AppText.title.copyWith(color: AppColors.white),
    ),
  );
}
