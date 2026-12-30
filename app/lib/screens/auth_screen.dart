import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../services/session_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/error_message.dart';
import '../widgets/form_panel.dart';
import '../widgets/labeled_field.dart';
import '../widgets/password_field.dart';

enum _Step { signIn, signUp, resetPassword, enterCode }

class AuthScreen extends StatefulWidget {
  const AuthScreen({required this.session, this.expiredEmail, super.key});

  final SessionController session;
  final String? expiredEmail;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late final _email = TextEditingController(text: widget.expiredEmail);
  final _password = TextEditingController();
  final _code = TextEditingController();
  _Step _step = _Step.signIn;

  String get _emailText => _email.text.trim();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  void _show(_Step step) => setState(() {
    if (_step != _Step.enterCode && step != _Step.enterCode) _password.clear();
    _code.clear();
    _step = step;
  });

  Future<void> _signIn() async {
    try {
      await widget.session.signIn(_emailText, _password.text);
      TextInput.finishAutofillContext();
    } on ApiException catch (error) {
      if (error.code != 'EMAIL_NOT_VERIFIED') rethrow;
      await _requestCode();
    }
  }

  Future<void> _signUp() async {
    await widget.session.auth.signUp(_emailText, _password.text);
    await _requestCode();
  }

  Future<void> _requestCode() async {
    await widget.session.auth.sendCode(_emailText);
    if (mounted) _show(_Step.enterCode);
  }

  Future<void> _resendCode() async {
    await widget.session.auth.sendCode(_emailText);
    if (!mounted) return;

    _code.clear();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('New code sent')));
  }

  Future<void> _submitCode() async {
    await widget.session.finishWithCode(_emailText, _code.text.trim(), _password.text);
    TextInput.finishAutofillContext();
  }

  @override
  Widget build(BuildContext context) {
    final (title, description) = switch (_step) {
      _Step.signIn when widget.expiredEmail != null => (
        'Sign in again',
        'Your session ended. Your library and history are still on this device.',
      ),
      _Step.signIn => ('Sign in to holloww', 'Your library and history follow you between devices.'),
      _Step.signUp => (
        'Create an account',
        "We'll email you a code to confirm the address. By creating an account you accept the terms at "
            '$policyAddress/terms. How your data is handled: $policyAddress/privacy.',
      ),
      _Step.resetPassword => ('Choose a new password', "We'll email you a code to confirm it's you."),
      _Step.enterCode => (
        'Enter the code',
        'If $_emailText can be used, we sent it a 6-digit code. It works for 10 minutes.',
      ),
    };

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: AppText.h1.copyWith(color: AppColors.white)),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(description, style: AppText.body.copyWith(color: AppColors.textSoft)),
                  const SizedBox(height: 24),
                  _buildForm(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() => switch (_step) {
    _Step.signIn => FormPanel(
      key: const ValueKey(_Step.signIn),
      submitLabel: 'Sign in',
      onSubmit: _signIn,
      fields: (submit) => [
        _EmailField(controller: _email),
        PasswordField(controller: _password, onSubmitted: submit),
      ],
      actions: ({required enabled, required run}) => [
        const SizedBox(height: 8),
        TextButton(
          onPressed: enabled ? () => _show(_Step.resetPassword) : null,
          child: const Text('Forgot password?'),
        ),
        TextButton(
          onPressed: enabled ? () => _show(_Step.signUp) : null,
          child: const Text('Create an account'),
        ),
      ],
    ),
    _Step.signUp || _Step.resetPassword => FormPanel(
      key: ValueKey(_step),
      submitLabel: _step == _Step.signUp ? 'Create account' : 'Send code',
      onSubmit: _step == _Step.signUp ? _signUp : _requestCode,
      fields: (submit) => [
        _EmailField(controller: _email),
        PasswordField(
          controller: _password,
          onSubmitted: submit,
          isNew: true,
          label: _step == _Step.signUp ? 'Password' : 'New password',
        ),
      ],
      actions: ({required enabled, required run}) => [
        const SizedBox(height: 8),
        TextButton(
          onPressed: enabled ? () => _show(_Step.signIn) : null,
          child: const Text('Back to sign in'),
        ),
      ],
    ),
    _Step.enterCode => FormPanel(
      key: const ValueKey(_Step.enterCode),
      submitLabel: 'Continue',
      onSubmit: _submitCode,
      fields: (submit) => [_CodeField(controller: _code, onSubmitted: submit)],
      actions: ({required enabled, required run}) => [
        const SizedBox(height: 8),
        TextButton(onPressed: enabled ? () => run(_resendCode) : null, child: const Text('Send a new code')),
        TextButton(
          onPressed: enabled ? () => _show(_Step.signIn) : null,
          child: const Text('Back to sign in'),
        ),
      ],
    ),
  };
}

class _EmailField extends StatelessWidget {
  const _EmailField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => LabeledField(
    label: 'Email',
    child: TextFormField(
      controller: controller,
      autofocus: controller.text.isEmpty,
      autocorrect: false,
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.username, AutofillHints.email],
      textInputAction: TextInputAction.next,
      validator: (value) =>
          RegExp(r'^\S+@\S+\.\S+$').hasMatch((value ?? '').trim()) ? null : 'Enter an email address',
      decoration: const InputDecoration(hintText: 'Your email address'),
    ),
  );
}

class _CodeField extends StatelessWidget {
  const _CodeField({required this.controller, required this.onSubmitted});

  final TextEditingController controller;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) => LabeledField(
    label: 'Code',
    child: TextFormField(
      controller: controller,
      autofocus: true,
      keyboardType: TextInputType.number,
      autofillHints: const [AutofillHints.oneTimeCode],
      textInputAction: TextInputAction.done,
      onEditingComplete: keepFocus,
      onFieldSubmitted: (_) => onSubmitted(),
      validator: (value) =>
          RegExp(r'^\d{6}$').hasMatch((value ?? '').trim()) ? null : 'Enter the 6 digits from the email',
      decoration: const InputDecoration(hintText: 'The 6 digits from the email'),
    ),
  );
}
