import 'package:flutter/material.dart';

import '../models/weather.dart';
import '../models/weather_condition.dart';
import '../models/weather_story.dart';

/// The colours of a page, chosen by the weather and the time of day.
enum SkyPalette {
  clearDay(Color(0xffffd95e), Color(0xff2b2100), Color(0xff574500)),
  clearNight(Color(0xff2c3a6b), Color(0xfff0f2fb), Color(0xffc3cbe8)),
  partlyCloudyDay(Color(0xffa9d3ee), Color(0xff0d2839), Color(0xff274659)),
  partlyCloudyNight(Color(0xff303d5c), Color(0xffeff2f9), Color(0xffc0c9dd)),
  cloudyDay(Color(0xffd6d5d1), Color(0xff232524), Color(0xff4c4f4c)),
  cloudyNight(Color(0xff30343a), Color(0xfff0f1f2), Color(0xffbcc1c7)),
  rainDay(Color(0xffb9ccd7), Color(0xff14242e), Color(0xff34495a)),
  rainNight(Color(0xff1d3240), Color(0xffe6eff4), Color(0xffabc0cc)),
  snowDay(Color(0xffeceff1), Color(0xff20282d), Color(0xff4c585f)),
  snowNight(Color(0xff3a4550), Color(0xfff3f6f8), Color(0xffc6d0d8)),
  stormDay(Color(0xff3f3a55), Color(0xfff2f0f8), Color(0xffc8c2da)),
  stormNight(Color(0xff28233a), Color(0xffeceaf4), Color(0xffb5aeca));

  const SkyPalette(this.background, this.text, this.secondaryText);

  factory SkyPalette.of(WeatherKind kind, {bool isDay = true}) =>
      switch (kind) {
        WeatherKind.clear => isDay ? clearDay : clearNight,
        WeatherKind.partlyCloudy => isDay ? partlyCloudyDay : partlyCloudyNight,
        WeatherKind.cloudy ||
        WeatherKind.fog => isDay ? cloudyDay : cloudyNight,
        WeatherKind.rain => isDay ? rainDay : rainNight,
        WeatherKind.snow => isDay ? snowDay : snowNight,
        WeatherKind.storm => isDay ? stormDay : stormNight,
      };

  factory SkyPalette.ofHour(HourlyWeather hour) =>
      SkyPalette.of(hour.condition.kind, isDay: hour.isDay);

  /// For a page about the next [hours].
  factory SkyPalette.ofNext(List<HourlyWeather> hours) =>
      SkyPalette.of(kindOfNext(hours), isDay: hours.first.isDay);

  /// For pages without weather, such as while loading. The splash screen in
  /// pubspec.yaml has the same background.
  static const neutral = cloudyDay;

  final Color background;
  final Color text;
  final Color secondaryText;

  static final _themes = {
    for (final palette in values) palette: palette._createTheme(),
  };

  static final _colors = {
    for (final palette in values)
      palette: SkyColors._(
        palette,
        palette.background,
        palette.text,
        palette.secondaryText,
      ),
  };

  ThemeData get theme => _themes[this]!;
  SkyColors get colors => _colors[this]!;

  /// By default, its digits would have the size of the temperature.
  TimePickerThemeData get _timePickerTheme {
    Color whereSelected(Color selected, Color other) =>
        WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected) ? selected : other,
        );
    final tint = text.withValues(alpha: 0.12);
    return TimePickerThemeData(
      backgroundColor: background,
      hourMinuteTextStyle: _textTheme.displaySmall,
      hourMinuteColor: whereSelected(tint, Colors.transparent),
      hourMinuteTextColor: text,
      timeSelectorSeparatorColor: WidgetStatePropertyAll(text),
      dayPeriodColor: whereSelected(tint, Colors.transparent),
      dayPeriodTextColor: text,
      dayPeriodBorderSide: BorderSide(color: text.withValues(alpha: 0.22)),
      dialBackgroundColor: text.withValues(alpha: 0.06),
      dialHandColor: text,
      dialTextColor: whereSelected(background, text),
      entryModeIconColor: text,
    );
  }

  ThemeData _createTheme() {
    final colors =
        ColorScheme.fromSeed(
          seedColor: background,
          brightness: ThemeData.estimateBrightnessForColor(background),
        ).copyWith(
          primary: text,
          onPrimary: background,
          surface: background,
          onSurface: text,
          onSurfaceVariant: secondaryText,
          outlineVariant: text.withValues(alpha: 0.22),
        );
    return ThemeData(
      colorScheme: colors,
      scaffoldBackgroundColor: background,
      fontFamily: 'Newsreader',
      textTheme: _textTheme.apply(bodyColor: text, displayColor: text),
      splashFactory: NoSplash.splashFactory,
      highlightColor: text.withValues(alpha: 0.06),
      timePickerTheme: _timePickerTheme,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: text,
        selectionColor: text.withValues(alpha: 0.2),
        selectionHandleColor: text,
      ),
    );
  }
}

/// The colours of a palette, or of a moment in the transition between two.
class SkyColors {
  const SkyColors._(
    this._palette,
    this.background,
    this.text,
    this.secondaryText,
  );

  /// The palette that the text belongs to.
  final SkyPalette _palette;
  final Color background;
  final Color text;
  final Color secondaryText;

  /// Fades from [a] to [b], with readable text at every [t].
  ///
  /// Fading dark text to light text on a background that does the opposite
  /// would make both the same grey for a long time. The text switches at once
  /// instead, as soon as the colour of [b] is easier to read. [withLightText]
  /// softens that.
  static SkyColors lerp(SkyColors a, SkyColors b, double t) {
    if (t <= 0) return a;
    if (t >= 1 || identical(a, b)) return b;
    final background = Color.lerp(a.background, b.background, t)!;
    final SkyPalette palette;
    final Color text;
    Color secondary;
    if (a._brightness == b._brightness) {
      palette = b._palette;
      text = Color.lerp(a.text, b.text, t)!;
      secondary = Color.lerp(a.secondaryText, b.secondaryText, t)!;
    } else {
      final side =
          contrastOf(b.text, background) > contrastOf(a.text, background)
          ? b
          : a;
      palette = side._palette;
      text = side.text;
      secondary = side.secondaryText;
    }
    // Moves towards the main text while the contrast is low.
    final strength = ((contrastOf(secondary, background) - 3) / 1.5).clamp(
      0.0,
      1.0,
    );
    secondary = Color.lerp(text, secondary, strength)!;
    return SkyColors._(palette, background, text, secondary);
  }

  /// Whether the text is light, on a dark background.
  bool get hasLightText => _brightness == Brightness.dark;

  /// These colours while the text changes between dark, at an [amount] of 0,
  /// and light, at 1.
  SkyColors withLightText(double amount) {
    final missing = hasLightText ? 1 - amount : amount;
    if (missing <= 0) return this;
    // All palettes have nearly the same dark and light text.
    final other = hasLightText
        ? SkyPalette.cloudyDay.text
        : SkyPalette.cloudyNight.text;
    return SkyColors._(
      _palette,
      background,
      Color.lerp(text, other, missing)!,
      Color.lerp(secondaryText, other, missing)!,
    );
  }

  Brightness get _brightness => _palette.theme.brightness;

  ThemeData get theme {
    final base = _palette.theme;
    if (identical(this, _palette.colors)) return base;
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: text,
        onPrimary: background,
        surface: background,
        onSurface: text,
        onSurfaceVariant: secondaryText,
        outlineVariant: text.withValues(alpha: 0.22),
      ),
      scaffoldBackgroundColor: background,
      textTheme: base.textTheme.apply(bodyColor: text, displayColor: text),
    );
  }
}

class SkyColorsTween extends Tween<SkyColors> {
  SkyColorsTween({super.begin, super.end});

  @override
  SkyColors lerp(double t) => SkyColors.lerp(begin!, end!, t);
}

/// The contrast ratio of two colours as defined by WCAG, from 1 to 21.
double contrastOf(Color a, Color b) {
  final first = a.computeLuminance() + 0.05;
  final second = b.computeLuminance() + 0.05;
  return first > second ? first / second : second / first;
}

final _textTheme = TextTheme(
  // The current temperature.
  displayLarge: _style(176, height: 0.9, weight: 300, spacing: -7),
  // The highest temperature of a day, and the lowest beside it.
  displayMedium: _style(120, height: 0.9, weight: 300, spacing: -4),
  displaySmall: _style(44, weight: 300),
  // The weather in words, now and on the page of a day.
  headlineLarge: _style(32, height: 1.25),
  headlineMedium: _style(26, height: 1.25),
  headlineSmall: _style(26),
  titleLarge: _style(22),
  titleMedium: _style(20),
  bodyLarge: _style(18, height: 1.4),
  bodyMedium: _style(16, height: 1.3),
  bodySmall: _style(15),
);

TextStyle _style(
  double size, {
  double height = 1.2,
  double weight = 400,
  double spacing = 0,
}) => TextStyle(
  fontSize: size,
  height: height,
  letterSpacing: spacing,
  fontWeight: FontWeight.values[weight ~/ 100 - 1],
  fontVariations: [
    FontVariation.weight(weight),
    // The font has finer shapes for larger sizes, from 6 to 72.
    FontVariation('opsz', size.clamp(6, 72)),
  ],
);
