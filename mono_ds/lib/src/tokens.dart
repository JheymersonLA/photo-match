import 'package:flutter/material.dart';

/// Cores semânticas. Só preto, branco e neutros sem matiz.
@immutable
class MonoColors extends ThemeExtension<MonoColors> {
  const MonoColors({
    required this.background,
    required this.surface,
    required this.surfaceHigh,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.textMuted,
    required this.inverse,
    required this.onInverse,
  });

  final Color background; // fundo da tela
  final Color surface; // cards e campos
  final Color surfaceHigh; // chips e item selecionado dentro de um card
  final Color border; // contorno decorativo
  final Color borderStrong; // contorno de controles (contraste >= 3:1)
  final Color text;
  final Color textMuted;
  final Color inverse; // botão primário e seleção
  final Color onInverse;

  static const dark = MonoColors(
    background: Color(0xFF000000),
    surface: Color(0xFF171717),
    surfaceHigh: Color(0xFF262626),
    border: Color(0xFF333333),
    borderStrong: Color(0xFF737373),
    text: Color(0xFFFFFFFF),
    textMuted: Color(0xFFA3A3A3),
    inverse: Color(0xFFFFFFFF),
    onInverse: Color(0xFF000000),
  );

  static const light = MonoColors(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFF5F5F5),
    surfaceHigh: Color(0xFFEBEBEB),
    border: Color(0xFFDDDDDD),
    borderStrong: Color(0xFF808080),
    text: Color(0xFF000000),
    textMuted: Color(0xFF5C5C5C),
    inverse: Color(0xFF000000),
    onInverse: Color(0xFFFFFFFF),
  );

  @override
  MonoColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceHigh,
    Color? border,
    Color? borderStrong,
    Color? text,
    Color? textMuted,
    Color? inverse,
    Color? onInverse,
  }) {
    return MonoColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      inverse: inverse ?? this.inverse,
      onInverse: onInverse ?? this.onInverse,
    );
  }

  @override
  MonoColors lerp(MonoColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return MonoColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceHigh: mix(surfaceHigh, other.surfaceHigh),
      border: mix(border, other.border),
      borderStrong: mix(borderStrong, other.borderStrong),
      text: mix(text, other.text),
      textMuted: mix(textMuted, other.textMuted),
      inverse: mix(inverse, other.inverse),
      onInverse: mix(onInverse, other.onInverse),
    );
  }
}

extension MonoContext on BuildContext {
  MonoColors get colors => Theme.of(this).extension<MonoColors>()!;
  TextTheme get type => Theme.of(this).textTheme;
}

abstract final class MonoSpace {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

abstract final class MonoRadius {
  static const sm = 10.0; // itens internos
  static const md = 14.0; // botões e linhas de opção
  static const lg = 20.0; // cards e campo de prompt
  static const xl = 28.0; // imagem principal
  static const full = 999.0; // abas e toggles
}

abstract final class MonoMotion {
  static const fast = Duration(milliseconds: 150);
}
