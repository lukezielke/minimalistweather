import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../state/app_settings.dart';
import 'story_writer.dart';
import 'units.dart';

/// Writes texts and values the way the user is used to.
class Formats {
  const Formats({
    required this.languageCode,
    required this.units,
    required this.uses24Hours,
  });

  factory Formats.of(BuildContext context) => Formats(
    languageCode: Localizations.localeOf(context).languageCode,
    units: SettingsScope.of(context).units,
    uses24Hours: MediaQuery.alwaysUse24HourFormatOf(context),
  );

  final String languageCode;
  final Units units;
  final bool uses24Hours;

  StoryWriter get writer => StoryWriter.forLanguage(languageCode, units);

  /// A temperature without decimals and with a proper minus sign.
  String degrees(double celsius) {
    final degrees = units.temperature(celsius);
    return degrees < 0 ? '−${-degrees}°' : '$degrees°';
  }

  String speed(double kilometresPerHour) => units.isMiles
      ? '${(kilometresPerHour / 1.609344).round()} mph'
      : '${kilometresPerHour.round()} km/h';

  /// An amount of rain. Small amounts keep one decimal, inches two.
  String rain(double millimetres) {
    if (units.isInches) return '${_decimal(millimetres / 25.4, 2)} in';
    final isSmall = (millimetres * 10).round() < 10;
    return '${_decimal(millimetres, isSmall ? 1 : 0)} mm';
  }

  String _decimal(double value, int digits) {
    final text = value.toStringAsFixed(digits);
    if (double.parse(text) == 0) return '0';
    return languageCode == 'de' ? text.replaceFirst('.', ',') : text;
  }

  /// Like 7 h 40 min.
  String duration(Duration duration) {
    final (hour, minute) = languageCode == 'de'
        ? ('Std.', 'Min.')
        : ('h', 'min');
    final minutes = duration.inMinutes % 60;
    return [
      '${duration.inHours} $hour',
      if (minutes > 0) '$minutes $minute',
    ].join(' ');
  }

  String percent(int value) => languageCode == 'de' ? '$value %' : '$value%';

  /// Like 07:05, or 7:05 AM. Full hours are short: 7 AM.
  String time(DateTime time) {
    final minute = '${time.minute}'.padLeft(2, '0');
    if (uses24Hours) return '${'${time.hour}'.padLeft(2, '0')}:$minute';
    final hour = (time.hour + 11) % 12 + 1;
    return '$hour${time.minute == 0 ? '' : ':$minute'} '
        '${time.hour < 12 ? 'AM' : 'PM'}';
  }

  String weekday(DateTime date) => DateFormat.EEEE(languageCode).format(date);
}
