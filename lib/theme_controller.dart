import 'package:flutter/material.dart';

class ThemeConfig {
  final ThemeMode themeMode;
  final Color seedColor;

  const ThemeConfig({
    required this.themeMode,
    required this.seedColor,
  });

  ThemeConfig copyWith({ThemeMode? themeMode, Color? seedColor}) => ThemeConfig(
        themeMode: themeMode ?? this.themeMode,
        seedColor: seedColor ?? this.seedColor,
      );
}

final ValueNotifier<ThemeConfig> themeConfigNotifier = ValueNotifier<ThemeConfig>(
  const ThemeConfig(themeMode: ThemeMode.system, seedColor: Colors.deepPurple),
);

@immutable
class AppGradients extends ThemeExtension<AppGradients> {
  final Color startColor;
  final Color endColor;

  const AppGradients({
    required this.startColor,
    required this.endColor,
  });

  @override
  AppGradients copyWith({Color? startColor, Color? endColor}) => AppGradients(
        startColor: startColor ?? this.startColor,
        endColor: endColor ?? this.endColor,
      );

  @override
  AppGradients lerp(ThemeExtension<AppGradients>? other, double t) {
    if (other is! AppGradients) return this;
    return AppGradients(
      startColor: Color.lerp(startColor, other.startColor, t) ?? startColor,
      endColor: Color.lerp(endColor, other.endColor, t) ?? endColor,
    );
  }

  static AppGradients fromSeed(Color seed) {
    final hsl = HSLColor.fromColor(seed);
    final start = hsl.withLightness((hsl.lightness + 0.15).clamp(0.0, 1.0)).toColor();
    final end = hsl.withHue((hsl.hue + 12) % 360).withLightness((hsl.lightness - 0.10).clamp(0.0, 1.0)).toColor();
    return AppGradients(startColor: start, endColor: end);
  }
}


