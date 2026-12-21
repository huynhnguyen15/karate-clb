import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_tokens.dart';

export 'app_tokens.dart';

/// Nhãn trạng thái đã duyệt: nền đỏ nhạt, chữ đỏ hinomaru.
const kApprovedStatusChipBackground = AppTokens.redSoft;
const kApprovedStatusChipForeground = AppTokens.primary;

const _colorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: AppTokens.primary,
  onPrimary: AppTokens.onPrimary,
  primaryContainer: AppTokens.redSoft,
  onPrimaryContainer: AppTokens.primary,
  secondary: AppTokens.ink,
  onSecondary: AppTokens.onPrimary,
  secondaryContainer: AppTokens.line,
  onSecondaryContainer: AppTokens.ink,
  tertiary: AppTokens.warning,
  onTertiary: AppTokens.onPrimary,
  tertiaryContainer: AppTokens.warningSoft,
  onTertiaryContainer: AppTokens.warning,
  error: AppTokens.danger,
  onError: AppTokens.onPrimary,
  errorContainer: AppTokens.redSoft,
  onErrorContainer: AppTokens.noteInk,
  surface: AppTokens.paper,
  onSurface: AppTokens.ink,
  onSurfaceVariant: AppTokens.ink2,
  outline: AppTokens.line,
  outlineVariant: AppTokens.line,
  shadow: AppTokens.ink,
  scrim: AppTokens.ink,
  inverseSurface: AppTokens.ink,
  onInverseSurface: AppTokens.paper,
  inversePrimary: AppTokens.redSoft,
  surfaceTint: Colors.transparent,
  surfaceContainerHighest: AppTokens.card,
  surfaceContainerHigh: AppTokens.card,
  surfaceContainer: AppTokens.card,
  surfaceContainerLow: AppTokens.paper,
  surfaceContainerLowest: AppTokens.card,
);

OutlineInputBorder _fieldBorder(Color color) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppTokens.radiusField),
    borderSide: BorderSide(color: color, width: AppTokens.fieldBorderWidth),
  );
}

TextTheme _textTheme(TextTheme base) {
  return base.copyWith(
    headlineSmall: base.headlineSmall?.copyWith(
      fontSize: 24,
      fontWeight: FontWeight.w800,
      color: AppTokens.ink,
    ),
    titleLarge: base.titleLarge?.copyWith(
      fontSize: AppTokens.titleScreen,
      fontWeight: FontWeight.w800,
      color: AppTokens.ink,
    ),
    titleMedium: base.titleMedium?.copyWith(
      fontSize: AppTokens.titleCard,
      fontWeight: FontWeight.w700,
      color: AppTokens.ink,
    ),
    titleSmall: base.titleSmall?.copyWith(
      fontSize: AppTokens.titleCardSm,
      fontWeight: FontWeight.w700,
      color: AppTokens.ink,
    ),
    bodyLarge: base.bodyLarge?.copyWith(
      fontSize: AppTokens.body,
      fontWeight: FontWeight.w400,
      color: AppTokens.ink,
    ),
    bodyMedium: base.bodyMedium?.copyWith(
      fontSize: AppTokens.bodySm,
      fontWeight: FontWeight.w400,
      color: AppTokens.ink,
    ),
    bodySmall: base.bodySmall?.copyWith(
      fontSize: AppTokens.caption,
      fontWeight: FontWeight.w400,
      color: AppTokens.ink2,
    ),
    labelLarge: base.labelLarge?.copyWith(
      fontSize: AppTokens.bodySm,
      fontWeight: FontWeight.w600,
      color: AppTokens.ink2,
    ),
    labelMedium: base.labelMedium?.copyWith(
      fontSize: AppTokens.caption,
      fontWeight: FontWeight.w600,
      color: AppTokens.ink2,
    ),
    labelSmall: base.labelSmall?.copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: AppTokens.muted,
      letterSpacing: 0.8,
    ),
  );
}

final ThemeData appTheme = () {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: _colorScheme,
    scaffoldBackgroundColor: AppTokens.paper,
    canvasColor: AppTokens.paper,
  );
  final textTheme = _textTheme(
    GoogleFonts.beVietnamProTextTheme(base.textTheme),
  );

  return base.copyWith(
    textTheme: textTheme,
    primaryTextTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: AppTokens.paper,
      foregroundColor: AppTokens.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: textTheme.titleLarge,
      iconTheme: const IconThemeData(color: AppTokens.ink, size: 24),
      actionsIconTheme: const IconThemeData(color: AppTokens.ink, size: 24),
      shape: const Border(
        bottom: BorderSide(color: AppTokens.ink, width: 1),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppTokens.card,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        side: const BorderSide(color: AppTokens.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppTokens.card,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      constraints: const BoxConstraints(minHeight: AppTokens.fieldHeight),
      labelStyle: textTheme.labelLarge,
      floatingLabelStyle: textTheme.labelLarge?.copyWith(color: AppTokens.ink2),
      hintStyle: textTheme.bodyLarge?.copyWith(color: AppTokens.muted),
      border: _fieldBorder(AppTokens.line),
      enabledBorder: _fieldBorder(AppTokens.line),
      focusedBorder: _fieldBorder(AppTokens.ink),
      errorBorder: _fieldBorder(AppTokens.primary),
      focusedErrorBorder: _fieldBorder(AppTokens.primary),
      disabledBorder: _fieldBorder(AppTokens.line),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppTokens.primary,
        foregroundColor: AppTokens.onPrimary,
        disabledBackgroundColor: AppTokens.muted,
        minimumSize: const Size(AppTokens.minTap, AppTokens.buttonHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusButton),
        ),
        textStyle: textTheme.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppTokens.onPrimary,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: AppTokens.card,
        foregroundColor: AppTokens.ink,
        minimumSize: const Size(AppTokens.minTap, AppTokens.buttonHeight),
        side: const BorderSide(
          color: AppTokens.line,
          width: AppTokens.fieldBorderWidth,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusButton),
        ),
        textStyle: textTheme.titleSmall?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppTokens.primary,
        minimumSize: const Size(AppTokens.minTap, AppTokens.minTap),
        textStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppTokens.primary,
      foregroundColor: AppTokens.onPrimary,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppTokens.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      elevation: 0,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return textTheme.labelSmall?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
          color: selected ? AppTokens.primary : AppTokens.muted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: selected ? AppTokens.primary : AppTokens.muted,
        );
      }),
    ),
    dividerTheme: const DividerThemeData(
      color: AppTokens.line,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppTokens.ink,
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: AppTokens.onPrimary),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppTokens.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusCardLg),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppTokens.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppTokens.redSoft,
      labelStyle: textTheme.labelSmall?.copyWith(
        color: AppTokens.primary,
        letterSpacing: 0,
      ),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppTokens.primary,
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(AppTokens.minTap, AppTokens.minTap),
        foregroundColor: AppTokens.ink,
      ),
    ),
  );
}();
