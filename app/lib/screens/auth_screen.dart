import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../services/session_controller.dart';
import '../utils/error_message.dart';
import '../widgets/auth_layout.dart';
import '../widgets/code_field.dart';
import '../widgets/form_panel.dart';
import '../widgets/labeled_field.dart';
import '../widgets/password_field.dart';

enum _Step { welcome, signIn, signUp, resetPassword, enterCode }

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
  late final _steps = [widget.expiredEmail == null ? _Step.welcome : _Step.signIn];

  _Step get _step => _steps.last;

  String get _emailText => _email.text.trim();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  // Returns to a step that was already open instead of opening it twice, so going back never loops.
  void _show(_Step step) => setState(() {
    if (_step != _Step.enterCode && step != _Step.enterCode) _password.clear();
    _code.clear();

    final opened = _steps.indexOf(step);
    opened == -1 ? _steps.add(step) : _steps.removeRange(opened + 1, _steps.length);
  });

  void _goBack() => _show(_steps[_steps.length - 2]);

  Future<void> _signIn() async {
    try {
      await widget.session.signIn(_emailText, _password.text);
      TextInput.finishAutofillContext();
    } on ApiException catch (error) {
      if (error.code != 'EMAIL_NOT_VERIFIED') rethrow;
      await _requestCode(from: _Step.signIn);
    }
  }

  Future<void> _signUp() async {
    await widget.session.auth.signUp(_emailText, _password.text);
    await _requestCode(from: _Step.signUp);
  }

  // Someone who went back while waiting stays where they went.
  Future<void> _requestCode({required _Step from}) async {
    if (!mounted || _step != from) return;

    await widget.session.auth.sendCode(_emailText);
    if (mounted && _step == from) _show(_Step.enterCode);
  }

  Future<void> _resendCode() async {
    await widget.session.auth.sendCode(_emailText);
    if (!mounted) return;

    _code.clear();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('New code sent')));
  }

  Future<void> _submitCode() async {
    await widget.session.finishWithCode(_emailText, _code.text, _password.text);
    TextInput.finishAutofillContext();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _steps.length == 1,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _goBack();
    },
    child: Scaffold(
      body: _step == _Step.welcome
          ? WelcomeLayout(onSignIn: () => _show(_Step.signIn), onSignUp: () => _show(_Step.signUp))
          : _buildStep(),
    ),
  );

  Widget _buildStep() {
    final (title, description) = switch (_step) {
      _Step.welcome || _Step.signIn when widget.expiredEmail != null => (
        'Sign in again',
        'Your session ended. Your library and history are still on this device.',
      ),
      _Step.welcome ||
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

    return AuthLayout(
      key: ValueKey(_step),
      title: title,
      description: description,
      onBack: _steps.length == 1 ? null : _goBack,
      child: _buildForm(),
    );
  }

  Widget _buildForm() => switch (_step) {
    _Step.welcome || _Step.signIn => FormPanel(
      key: const ValueKey(_Step.signIn),
      isTall: true,
      submitLabel: 'Sign in',
      onSubmit: _signIn,
      fields: (submit) => [
        _EmailField(controller: _email),
        PasswordField(controller: _password, onSubmitted: submit),
      ],
      actions: ({required enabled, required run}) => [
        const SizedBox(height: 12),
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
      isTall: true,
      submitLabel: _step == _Step.signUp ? 'Create account' : 'Send code',
      onSubmit: _step == _Step.signUp ? _signUp : () => _requestCode(from: _Step.resetPassword),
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
        const SizedBox(height: 12),
        TextButton(
          onPressed: enabled ? () => _show(_Step.signIn) : null,
          child: const Text('Back to sign in'),
        ),
      ],
    ),
    _Step.enterCode => FormPanel(
      key: const ValueKey(_Step.enterCode),
      isTall: true,
      submitLabel: 'Continue',
      onSubmit: _submitCode,
      fields: (submit) => [CodeField(controller: _code, onSubmitted: submit)],
      actions: ({required enabled, required run}) => [
        const SizedBox(height: 12),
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
