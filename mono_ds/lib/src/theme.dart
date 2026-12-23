import 'package:flutter/material.dart';

import 'tokens.dart';

abstract final class MonoTheme {
  static ThemeData get dark => _build(MonoColors.dark, Brightness.dark);
  static ThemeData get light => _build(MonoColors.light, Brightness.light);

  static TextStyle _style(double size, int weight, Color color,
      {double height = 1.35}) {
    return TextStyle(
      fontFamily: 'Urbanist',
      package: 'mono_ds',
      fontSize: size,
      height: height,
      color: color,
      fontWeight: FontWeight.values[weight ~/ 100 - 1],
      // Necessário para o peso funcionar com fonte variável.
      fontVariations: [FontVariation('wght', weight.toDouble())],
    );
  }

  static ThemeData _build(MonoColors c, Brightness brightness) {
    // Escala do projeto: 46 / 22 / 16 / 14.
    final text = TextTheme(
      displayLarge: _style(46, 400, c.text, height: 1.1),
      headlineMedium: _style(32, 400, c.text, height: 1.15), // H1 no mobile
      titleLarge: _style(22, 500, c.text),
      bodyLarge: _style(16, 400, c.text),
      bodyMedium: _style(14, 400, c.text),
      labelLarge: _style(16, 600, c.text),
      labelMedium: _style(14, 500, c.text),
      bodySmall: _style(12, 400, c.textMuted),
    );

    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.inverse,
      onPrimary: c.onInverse,
      secondary: c.inverse,
      onSecondary: c.onInverse,
      // Sem cor: erro precisa de ícone e texto, nunca só de estilo.
      error: c.text,
      onError: c.background,
      surface: c.background,
      onSurface: c.text,
      onSurfaceVariant: c.textMuted,
      surfaceContainerHighest: c.surfaceHigh,
      outline: c.borderStrong,
      outlineVariant: c.border,
      surfaceTint: Colors.transparent,
    );

    OutlineInputBorder input(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(MonoRadius.md),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      textTheme: text,
      extensions: [c],
      iconTheme: IconThemeData(color: c.text, size: 20),
      dividerColor: c.border,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        hintStyle: text.bodyLarge!.copyWith(color: c.textMuted),
        contentPadding: const EdgeInsets.all(MonoSpace.md),
        enabledBorder: input(c.borderStrong),
        focusedBorder: input(c.text, 2),
        errorBorder: input(c.text, 2),
        focusedErrorBorder: input(c.text, 2),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.onInverse : c.inverse,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.inverse : c.surfaceHigh,
        ),
        trackOutlineColor: WidgetStatePropertyAll(c.borderStrong),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.inverse,
        contentTextStyle: text.bodyMedium!.copyWith(color: c.onInverse),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MonoRadius.md),
        ),
      ),
    );
  }
}
