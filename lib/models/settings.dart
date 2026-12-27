import 'dart:ui';

import '../text/units.dart';

enum Language {
  english('en', 'English'),
  german('de', 'Deutsch');

  const Language(this.code, this.label);

  final String code;

  /// The name in the language itself.
  final String label;

  Locale get locale => Locale(code);
}

/// What the user picked on the settings page.
class Settings {
  const Settings({this.language = Language.english, this.units = Units.metric});

  factory Settings.fromJson(Map<String, dynamic> json) => Settings(
    language: Language.values.firstWhere(
      (language) => language.code == json['language'],
      orElse: () => Language.english,
    ),
    units: Units(
      isFahrenheit: json['fahrenheit'] == true,
      isMiles: json['miles'] == true,
      isInches: json['inches'] == true,
    ),
  );

  final Language language;
  final Units units;

  Map<String, dynamic> toJson() => {
    'language': language.code,
    'fahrenheit': units.isFahrenheit,
    'miles': units.isMiles,
    'inches': units.isInches,
  };

  Settings copyWith({
    Language? language,
    bool? isFahrenheit,
    bool? isMiles,
    bool? isInches,
  }) => Settings(
    language: language ?? this.language,
    units: Units(
      isFahrenheit: isFahrenheit ?? units.isFahrenheit,
      isMiles: isMiles ?? units.isMiles,
      isInches: isInches ?? units.isInches,
    ),
  );
}
