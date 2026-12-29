/// An official warning of the German weather service, the DWD.
class WeatherWarning {
  const WeatherWarning({
    required this.code,
    required this.level,
    required this.start,
    required this.end,
    required this.validUntil,
    required this.texts,
  });

  /// Reads an alert of the Bright Sky API. Null if it isn't worth showing.
  static WeatherWarning? fromAlert(
    Map<String, dynamic> json, {
    required DateTime loadedAt,
  }) {
    final code = json['event_code'] as int? ?? 0;
    final level = _levels.indexOf(json['severity'] as String? ?? '') + 1;
    if (level < 2 && !_alwaysShown.contains(code)) return null;
    if (_tests.contains(code) || json['response_type'] == 'allclear') {
      return null;
    }
    // These announce that there may be a warning later.
    final headline = json['headline_de'] as String? ?? '';
    if (headline.toUpperCase().contains('VORABINFORMATION')) return null;

    final start = DateTime.parse((json['onset'] ?? json['effective']) as String)
        .toUtc();
    final end = switch (json['expires']) {
      final String text => DateTime.parse(text).toUtc(),
      _ => null,
    };
    return WeatherWarning(
      code: code,
      level: level,
      start: start,
      end: end,
      validUntil: end ?? loadedAt.toUtc().add(_ageWithoutEnd),
      texts: {
        for (final language in const ['de', 'en'])
          language: (
            event: json['event_$language'] as String? ?? '',
            description: json['description_$language'] as String? ?? '',
            instruction: json['instruction_$language'] as String? ?? '',
          ),
      },
    );
  }

  factory WeatherWarning.fromJson(Map<String, dynamic> json) => WeatherWarning(
    code: json['code'] as int,
    level: json['level'] as int,
    start: DateTime.parse(json['start'] as String),
    end: switch (json['end']) {
      final String text => DateTime.parse(text),
      _ => null,
    },
    validUntil: DateTime.parse(json['valid_until'] as String),
    texts: {
      for (final MapEntry(:key, :value)
          in (json['texts'] as Map<String, dynamic>).entries)
        key: (
          event: value['event'] as String,
          description: value['description'] as String,
          instruction: value['instruction'] as String,
        ),
    },
  );

  Map<String, dynamic> toJson() => {
    'code': code,
    'level': level,
    'start': start.toIso8601String(),
    'end': end?.toIso8601String(),
    'valid_until': validUntil.toIso8601String(),
    'texts': {
      for (final MapEntry(:key, :value) in texts.entries)
        key: {
          'event': value.event,
          'description': value.description,
          'instruction': value.instruction,
        },
    },
  };

  /// From level 1 to 4.
  static const _levels = ['minor', 'moderate', 'severe', 'extreme'];

  /// Slippery roads and heat matter even at level 1.
  static const _alwaysShown = {84, 247};
  static const _tests = {98, 99};
  static const _ageWithoutEnd = Duration(hours: 12);

  /// What it is about, as numbered by the DWD.
  final int code;

  /// From 1 to 4. From 3 on, the DWD speaks of severe weather.
  final int level;

  /// Unlike the times of the forecast, these are real moments, in UTC.
  final DateTime start;

  /// Null if no end is in sight.
  final DateTime? end;

  /// When to stop showing it, even if there is no [end].
  final DateTime validUntil;

  /// The official texts, by language code.
  final Map<String, ({String event, String description, String instruction})>
  texts;

  /// Null unless it only applies to places above this many metres, which only
  /// the text mentions.
  int? get aboveMetres {
    final match = RegExp(r'oberhalb (?:von )?(\d+) m\b')
        .firstMatch(texts['de']?.description ?? '');
    return match == null ? null : int.parse(match[1]!);
  }

  bool isOverAt(DateTime moment) => !validUntil.isAfter(moment);
}

/// The [warnings] that are not over at [moment], the most important one first.
List<WeatherWarning> warningsFrom(
  List<WeatherWarning> warnings,
  DateTime moment,
) =>
    warnings.where((warning) => !warning.isOverAt(moment)).toList()
      ..sort((a, b) {
        final byLevel = b.level.compareTo(a.level);
        return byLevel != 0 ? byLevel : a.start.compareTo(b.start);
      });
