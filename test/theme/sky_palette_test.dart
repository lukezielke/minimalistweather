import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/weather_condition.dart';
import 'package:minimal_weather/theme/sky_palette.dart';

void main() {
  test('all text is readable, even where the background is tinted', () {
    for (final palette in SkyPalette.values) {
      final tinted = Color.lerp(palette.background, palette.text, 0.05)!;
      for (final text in [palette.text, palette.secondaryText]) {
        for (final background in [palette.background, tinted]) {
          expect(
            contrastOf(text, background),
            greaterThanOrEqualTo(4.5),
            reason: palette.name,
          );
        }
      }
    }
  });

  test('text stays visible during every fade, even an interrupted one', () {
    void check(SkyColors colors, String reason) {
      for (final text in [colors.text, colors.secondaryText]) {
        expect(
          contrastOf(text, colors.background),
          greaterThanOrEqualTo(3),
          reason: reason,
        );
      }
    }

    for (final from in SkyPalette.values) {
      for (final to in SkyPalette.values) {
        for (var i = 0; i <= 50; i++) {
          final colors = SkyColors.lerp(from.colors, to.colors, i / 50);
          check(colors, '${from.name} to ${to.name} at $i');
          if (i % 10 != 0) continue;
          for (final next in SkyPalette.values) {
            for (var j = 0; j <= 10; j++) {
              check(
                SkyColors.lerp(colors, next.colors, j / 10),
                '${from.name} to ${to.name} at $i, then ${next.name} at $j',
              );
            }
          }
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
