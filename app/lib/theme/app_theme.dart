import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/app_icon.dart';
import 'app_colors.dart';
import 'app_icons.dart';
import 'app_text.dart';

const _outline = BorderSide(color: AppColors.line, width: 1.2);
const _focusOutline = BorderSide(color: AppColors.white, width: 2);

const _colors = ColorScheme.dark(
  primary: AppColors.white,
  onPrimary: AppColors.background,
  secondary: AppColors.silver,
  onSecondary: AppColors.background,
  secondaryContainer: AppColors.raised,
  onSecondaryContainer: AppColors.white,
  surface: AppColors.background,
  onSurface: AppColors.text,
  onSurfaceVariant: AppColors.textSoft,
  surfaceContainerLowest: AppColors.background,
  surfaceContainerLow: AppColors.well,
  surfaceContainer: AppColors.card,
  surfaceContainerHigh: AppColors.card,
  surfaceContainerHighest: AppColors.card,
  outline: AppColors.line,
  outlineVariant: AppColors.line,
  error: AppColors.error,
  onError: AppColors.background,
  scrim: AppColors.scrim,
  surfaceTint: Colors.transparent,
);

const _text = TextTheme(
  headlineMedium: AppText.h1,
  headlineSmall: AppText.display,
  titleLarge: AppText.title,
  titleMedium: AppText.tab,
  titleSmall: AppText.row,
  bodyLarge: AppText.body,
  bodyMedium: AppText.body,
  bodySmall: AppText.chip,
  labelLarge: AppText.row,
  labelMedium: AppText.chip,
  labelSmall: AppText.label,
);

ThemeData buildTheme({Color background = AppColors.background}) => ThemeData(
  colorScheme: _colors,
  scaffoldBackgroundColor: background,
  fontFamily: AppText.body.fontFamily,
  textTheme: _text,
  // Desktops would otherwise get smaller controls than the design has.
  visualDensity: VisualDensity.standard,
  splashFactory: InkSparkle.splashFactory,
  focusColor: AppColors.white.withValues(alpha: 0.24),
  appBarTheme: AppBarThemeData(
    backgroundColor: background,
    scrolledUnderElevation: 0,
    titleTextStyle: AppText.title.copyWith(color: AppColors.white),
    systemOverlayStyle: systemBars,
  ),
  actionIconTheme: ActionIconThemeData(backButtonIconBuilder: (_) => const AppIcon(AppIcons.arrowLeft)),
  filledButtonTheme: FilledButtonThemeData(style: _pill(_filledColor, AppColors.background)),
  outlinedButtonTheme: OutlinedButtonThemeData(style: _pill(null, AppColors.text, outline: _outline)),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.text,
      textStyle: AppText.chip,
      minimumSize: const Size(48, 48),
      shape: const StadiumBorder(),
    ).copyWith(side: _focusedSide(null)),
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(
      foregroundColor: AppColors.text,
      minimumSize: const Size.square(48),
    ).copyWith(side: _focusedSide(null)),
  ),
  chipTheme: ChipThemeData(
    color: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected) ? AppColors.raised : Colors.transparent,
    ),
    side: WidgetStateBorderSide.resolveWith((states) {
      if (states.contains(WidgetState.focused)) return _focusOutline;

      return states.contains(WidgetState.selected) ? _outline.copyWith(color: AppColors.raised) : _outline;
    }),
    shape: const StadiumBorder(),
    labelStyle: AppText.chip.copyWith(
      color: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AppColors.white : AppColors.textSoft,
      ),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
    labelPadding: EdgeInsets.zero,
  ),
  inputDecorationTheme: InputDecorationThemeData(
    filled: true,
    fillColor: AppColors.card,
    hintStyle: AppText.body.copyWith(color: AppColors.textSoft),
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    enabledBorder: _fieldBorder(const BorderSide(color: AppColors.line)),
    focusedBorder: _fieldBorder(const BorderSide(color: AppColors.white, width: 1.6)),
    errorBorder: _fieldBorder(const BorderSide(color: AppColors.error)),
    focusedErrorBorder: _fieldBorder(const BorderSide(color: AppColors.error, width: 1.6)),
  ),
  menuTheme: const MenuThemeData(
    style: MenuStyle(
      backgroundColor: WidgetStatePropertyAll(AppColors.card),
      padding: WidgetStatePropertyAll(EdgeInsets.all(8)),
      side: WidgetStatePropertyAll(BorderSide(color: AppColors.line)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(26))),
      ),
    ),
  ),
  menuButtonTheme: MenuButtonThemeData(
    style: MenuItemButton.styleFrom(
      foregroundColor: AppColors.text,
      iconColor: AppColors.text,
      textStyle: AppText.row,
      minimumSize: const Size(180, 52),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20))),
    ),
  ),
  popupMenuTheme: PopupMenuThemeData(
    color: AppColors.card,
    menuPadding: const EdgeInsets.symmetric(vertical: 8),
    labelTextStyle: WidgetStatePropertyAll(AppText.row.copyWith(color: AppColors.text)),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(26)),
      side: BorderSide(color: AppColors.line),
    ),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppColors.raised,
    contentTextStyle: AppText.body.copyWith(color: AppColors.text),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20))),
  ),
  sliderTheme: SliderThemeData(
    activeTrackColor: AppColors.white,
    inactiveTrackColor: AppColors.line,
    thumbColor: AppColors.white,
    trackHeight: 4,
    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10, elevation: 0),
    tickMarkShape: SliderTickMarkShape.noTickMark,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    valueIndicatorColor: AppColors.raised,
    valueIndicatorTextStyle: const TextStyle(color: AppColors.white),
  ),
  listTileTheme: ListTileThemeData(
    iconColor: AppColors.text,
    titleTextStyle: AppText.row.copyWith(color: AppColors.text),
    subtitleTextStyle: AppText.body.copyWith(color: AppColors.textSoft),
  ),
);

const systemBars = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.light,
);

ButtonStyle _pill(WidgetStateProperty<Color>? background, Color foreground, {BorderSide? outline}) =>
    ButtonStyle(
      backgroundColor: background,
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) ? AppColors.textSoft : foreground,
      ),
      iconColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) ? AppColors.textSoft : foreground,
      ),
      iconSize: const WidgetStatePropertyAll(20),
      side: _focusedSide(outline),
      textStyle: const WidgetStatePropertyAll(AppText.row),
      minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
    );

// A white outline would not show on a white button, so the button also turns silver.
final _filledColor = WidgetStateProperty.resolveWith((states) {
  if (states.contains(WidgetState.disabled)) return AppColors.raised;

  return states.contains(WidgetState.focused) ? AppColors.silver : AppColors.white;
});

WidgetStateProperty<BorderSide?> _focusedSide(BorderSide? side) =>
    WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.focused) ? _focusOutline : side);

OutlineInputBorder _fieldBorder(BorderSide side) =>
    OutlineInputBorder(borderRadius: const BorderRadius.all(Radius.circular(18)), borderSide: side);
