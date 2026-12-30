import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_text.dart';
import 'app_logo.dart';
import 'pattern_art.dart';
import 'round_icon_button.dart';

// Below this, the artwork and the form do not fit beside each other.
const _splitWidth = 840.0;
const _formWidth = 364.0;
const _artWidth = 450.0;

bool _isSplit(BuildContext context) => MediaQuery.sizeOf(context).width >= _splitWidth;

class AuthLayout extends StatelessWidget {
  const AuthLayout({
    required this.title,
    required this.description,
    required this.onBack,
    required this.child,
    super.key,
  });

  final String title;
  final String description;
  final VoidCallback? onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) => _isSplit(context)
      ? _Split(artOpacity: 0.3, onBack: onBack, child: _buildForm())
      : Stack(
          fit: StackFit.expand,
          children: [
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: HeaderPattern(
                Pattern.grid,
                width: _artWidth,
                top: -292,
                opacity: 0.3,
                fadeStart: 60,
                fadeHeight: 190,
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(24, min(208, constraints.maxHeight * 0.24), 24, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: _formWidth + 36),
                      child: _buildForm(),
                    ),
                  ),
                ),
              ),
            ),
            if (onBack case final onBack?)
              Positioned(
                top: 0,
                left: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 0, 0),
                    child: _BackButton(onBack),
                  ),
                ),
              ),
          ],
        );

  Widget _buildForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text(title, style: AppText.h1.copyWith(color: AppColors.white)),
      ),
      const SizedBox(height: 8),
      SelectableText(description, style: AppText.body.copyWith(color: AppColors.textSoft)),
      const SizedBox(height: 28),
      child,
    ],
  );
}

class WelcomeLayout extends StatelessWidget {
  const WelcomeLayout({required this.onSignIn, required this.onSignUp, super.key});

  final VoidCallback onSignIn;
  final VoidCallback onSignUp;

  @override
  Widget build(BuildContext context) => _isSplit(context)
      ? _Split(artOpacity: 0.6, onBack: null, child: _buildContent())
      : Stack(
          fit: StackFit.expand,
          children: [
            const _WelcomeArt(),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      heightFactor: 1,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: _formWidth + 36),
                          child: _buildContent(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );

  Widget _buildContent() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      const Align(alignment: Alignment.centerLeft, child: AppLogo(size: 42)),
      const SizedBox(height: 22),
      Text(
        'Your library and history follow you between devices.',
        style: AppText.intro.copyWith(color: AppColors.textSoft),
      ),
      const SizedBox(height: 42),
      FilledButton(style: _tall, onPressed: onSignIn, child: const Text('Sign in')),
      const SizedBox(height: 12),
      OutlinedButton(style: _tall, onPressed: onSignUp, child: const Text('Create an account')),
    ],
  );
}

const _tall = ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(64, 56)));

class _WelcomeArt extends StatelessWidget {
  const _WelcomeArt();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Stack(
      alignment: Alignment.topCenter,
      children: [
        const Positioned(top: -22, child: PatternArt(Pattern.grid, width: _artWidth, opacity: 0.6)),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: constraints.maxHeight * 0.53,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.background.withValues(alpha: 0),
                  AppColors.background.withValues(alpha: 0.95),
                  AppColors.background,
                ],
                stops: const [0, 0.32, 1],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Split extends StatelessWidget {
  const _Split({required this.artOpacity, required this.onBack, required this.child});

  final double artOpacity;
  final VoidCallback? onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(16),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: AppColors.well, borderRadius: BorderRadius.circular(28)),
            child: FittedBox(
              fit: BoxFit.cover,
              child: PatternArt(Pattern.grid, width: _artWidth, opacity: artOpacity),
            ),
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 80, 24, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _formWidth),
                    child: child,
                  ),
                ),
              ),
              if (onBack case final onBack?) Positioned(top: 24, left: 8, child: _BackButton(onBack)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _BackButton extends StatelessWidget {
  const _BackButton(this.onPressed);

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => RoundIconButton(
    icon: AppIcons.arrowLeft,
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    onPressed: onPressed,
  );
}
