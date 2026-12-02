import 'package:material_ui/material_ui.dart';

class HefAccentColors extends ThemeExtension<HefAccentColors> {
  const HefAccentColors({
    required this.yellow,
    required this.blue,
    required this.green,
    required this.pink,
  });

  final Color yellow;
  final Color blue;
  final Color green;
  final Color pink;

  @override
  HefAccentColors copyWith({
    Color? yellow,
    Color? blue,
    Color? green,
    Color? pink,
  }) {
    return HefAccentColors(
      yellow: yellow ?? this.yellow,
      blue: blue ?? this.blue,
      green: green ?? this.green,
      pink: pink ?? this.pink,
    );
  }

  @override
  HefAccentColors lerp(ThemeExtension<HefAccentColors>? other, double t) {
    if (other is! HefAccentColors) return this;

    return HefAccentColors(
      yellow: Color.lerp(yellow, other.yellow, t)!,
      blue: Color.lerp(blue, other.blue, t)!,
      green: Color.lerp(green, other.green, t)!,
      pink: Color.lerp(pink, other.pink, t)!,
    );
  }
}
