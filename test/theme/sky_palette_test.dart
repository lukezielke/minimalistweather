import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/weather_condition.dart';
import 'package:minimal_weather/theme/sky_palette.dart';

void main() {
  double contrast(Color a, Color b) {
    final [dark, light] = [a.computeLuminance(), b.computeLuminance()]..sort();
    return (light + 0.05) / (dark + 0.05);
  }

  test('all text is readable, even where the background is tinted', () {
    for (final palette in SkyPalette.values) {
      final tinted = Color.lerp(palette.background, palette.text, 0.05)!;
      for (final text in [palette.text, palette.secondaryText]) {
        for (final background in [palette.background, tinted]) {
          expect(
            contrast(text, background),
            greaterThanOrEqualTo(4.5),
            reason: palette.name,
          );
        }
      }
    }
  });

  test('nights are dark', () {
    for (final kind in WeatherKind.values) {
      final night = SkyPalette.of(kind, isDay: false);
      expect(night.theme.brightness, Brightness.dark, reason: night.name);
    }
    expect(SkyPalette.of(WeatherKind.storm).theme.brightness, Brightness.dark);
    expect(SkyPalette.of(WeatherKind.clear).theme.brightness, Brightness.light);
  });
}
