import 'air_quality.dart';
import 'weather_condition.dart';
import 'weather_warning.dart';

/// A forecast as returned by the Open-Meteo API.
///
/// All times are what a clock at the forecast's location shows, stored as UTC.
/// Stored as local times, they would be shifted by the time zone rules of the
/// device, which can be on the other side of the world.
class Weather {
  const Weather({
    required this.utcOffset,
    required this.hourly,
    required this.daily,
    this.quarters = const [],
    this.air,
    this.warnings,
    this.isSouthern = false,
  });

  /// Versions before 1.1 stored forecasts without `minutely_15`, `air` and
  /// `is_southern`, which is ours: the exact latitude doesn't need to be stored.
  factory Weather.fromJson(Map<String, dynamic> json) => Weather(
    utcOffset: Duration(seconds: json['utc_offset_seconds'] as int),
    hourly: HourlyWeather.listFromJson(json['hourly'] as Map<String, dynamic>),
    daily: DailyWeather.listFromJson(json['daily'] as Map<String, dynamic>),
    quarters: switch (json['minutely_15']) {
      final Map<String, dynamic> quarters => QuarterHour.listFromJson(quarters),
      _ => const [],
    },
    air: switch (json['air']) {
      final Map<String, dynamic> air => AirQuality.fromJson(air),
      _ => null,
    },
    warnings: switch (json['warnings']) {
      final List<dynamic> warnings => [
        for (final warning in warnings)
          WeatherWarning.fromJson(warning as Map<String, dynamic>),
      ],
      _ => null,
    },
    isSouthern:
        json['is_southern'] as bool? ?? (json['latitude'] as num? ?? 0) < 0,
  );

  Weather copyWith({AirQuality? air, List<WeatherWarning>? warnings}) =>
      Weather(
        utcOffset: utcOffset,
        hourly: hourly,
        daily: daily,
        quarters: quarters,
        air: air ?? this.air,
        warnings: warnings ?? this.warnings,
        isSouthern: isSouthern,
      );

  /// The same format as [Weather.fromJson] reads, to store the forecast.
  Map<String, dynamic> toJson() => {
    'utc_offset_seconds': utcOffset.inSeconds,
    'hourly': HourlyWeather.listToJson(hourly),
    'daily': DailyWeather.listToJson(daily),
    'minutely_15': {
      'time': [for (final quarter in quarters) _formatTime(quarter.time)],
      'precipitation': [for (final quarter in quarters) quarter.precipitation],
    },
    'air': ?air?.toJson(),
    'warnings': ?warnings?.map((warning) => warning.toJson()).toList(),
    'is_southern': isSouthern,
  };

  final Duration utcOffset;

  /// One entry per hour, starting at midnight of the day before it was loaded.
  final List<HourlyWeather> hourly;

  /// One entry per day, starting with the day before it was loaded.
  final List<DailyWeather> daily;

  /// Precipitation for some hours after it was loaded.
  final List<QuarterHour> quarters;

  /// Null if it couldn't be loaded.
  final AirQuality? air;

  /// Official warnings, only for Germany. Null if they couldn't be loaded.
  final List<WeatherWarning>? warnings;

  /// Whether the location is south of the equator.
  final bool isSouthern;

  /// What a clock at the forecast's location shows at [moment].
  DateTime localTime(DateTime moment) => moment.toUtc().add(utcOffset);

  /// The 24 hours from the one containing [moment], or fewer if the forecast
  /// ends before that. Never empty.
  List<HourlyWeather> next24Hours(DateTime moment) {
    final now = localTime(moment);
    final current = hourly.lastIndexWhere((hour) => !hour.time.isAfter(now));
    return hourly.skip(current < 0 ? 0 : current).take(24).toList();
  }

  /// The day containing [moment].
  DailyWeather dayAt(DateTime moment) {
    final now = localTime(moment);
    return daily.lastWhere(
      (day) => !day.date.isAfter(now),
      orElse: () => daily.first,
    );
  }

  /// The day before the one containing [moment], if it is known.
  DailyWeather? dayBefore(DateTime moment) {
    final yesterday = dayAt(moment).date.subtract(const Duration(days: 1));
    return daily.where((day) => day.date == yesterday).firstOrNull;
  }

  /// The days after the one containing [moment].
  List<DailyWeather> daysAfter(DateTime moment) {
    final today = dayAt(moment);
    return daily.where((day) => day.date.isAfter(today.date)).toList();
  }

  List<HourlyWeather> hoursOf(DailyWeather day) {
    final end = day.date.add(const Duration(days: 1));
    return hourly
        .where((h) => !h.time.isBefore(day.date) && h.time.isBefore(end))
        .toList();
  }
}

class QuarterHour {
  const QuarterHour(this.time, this.precipitation);

  final DateTime time;

  /// In millimetres.
  final double precipitation;

  bool get isWet => precipitation >= 0.1;

  static List<QuarterHour> listFromJson(Map<String, dynamic> json) => [
    for (final (i, time) in (json['time'] as List).indexed)
      QuarterHour(
        _parseTime(time as String),
        (json['precipitation'][i] as num?)?.toDouble() ?? 0,
      ),
  ];
}

class HourlyWeather {
  const HourlyWeather({
    required this.time,
    required this.isDay,
    required this.condition,
    required this.temperature,
    required this.feelsLike,
    required this.precipitation,
    required this.precipitationProbability,
    required this.humidity,
    required this.windSpeed,
    this.windGusts,
    this.windDirection,
  });

  final DateTime time;
  final bool isDay;
  final WeatherCondition condition;
  final double temperature;
  final double feelsLike;

  /// In millimetres.
  final double precipitation;

  /// In percent, null if the API has no value for this hour.
  final int? precipitationProbability;

  /// In percent.
  final int humidity;

  /// In kilometres per hour.
  final double windSpeed;

  /// In kilometres per hour. Versions before 1.3 didn't store this and the
  /// direction.
  final double? windGusts;

  /// Where the wind comes from, in degrees clockwise from north.
  final double? windDirection;

  static List<HourlyWeather> listFromJson(Map<String, dynamic> json) => [
    for (var i = 0; i < (json['time'] as List).length; i++)
      HourlyWeather(
        time: _parseTime(json['time'][i] as String),
        isDay: json['is_day'][i] == 1,
        condition: WeatherCondition.fromCode(json['weather_code'][i] as int),
        temperature: (json['temperature_2m'][i] as num).toDouble(),
        feelsLike: (json['apparent_temperature'][i] as num).toDouble(),
        precipitation: (json['precipitation'][i] as num?)?.toDouble() ?? 0,
        precipitationProbability: json['precipitation_probability'][i] as int?,
        humidity: (json['relative_humidity_2m'][i] as num).round(),
        windSpeed: (json['wind_speed_10m'][i] as num).toDouble(),
        windGusts: (json['wind_gusts_10m']?[i] as num?)?.toDouble(),
        windDirection: (json['wind_direction_10m']?[i] as num?)?.toDouble(),
      ),
  ];

  static Map<String, dynamic> listToJson(List<HourlyWeather> hours) => {
    'time': [for (final hour in hours) _formatTime(hour.time)],
    'is_day': [for (final hour in hours) hour.isDay ? 1 : 0],
    'weather_code': [for (final hour in hours) hour.condition.code],
    'temperature_2m': [for (final hour in hours) hour.temperature],
    'apparent_temperature': [for (final hour in hours) hour.feelsLike],
    'precipitation': [for (final hour in hours) hour.precipitation],
    'precipitation_probability': [
      for (final hour in hours) hour.precipitationProbability,
    ],
    'relative_humidity_2m': [for (final hour in hours) hour.humidity],
    'wind_speed_10m': [for (final hour in hours) hour.windSpeed],
    'wind_gusts_10m': [for (final hour in hours) hour.windGusts],
    'wind_direction_10m': [for (final hour in hours) hour.windDirection],
  };
}

class DailyWeather {
  const DailyWeather({
    required this.date,
    required this.condition,
    required this.temperatureMax,
    required this.temperatureMin,
    required this.feelsLikeMax,
    required this.sunrise,
    required this.sunset,
    required this.uvIndexMax,
    required this.precipitationSum,
    required this.windSpeedMax,
    required this.humidityMean,
    this.windGustsMax,
    this.windDirection,
  });

  /// Midnight at the start of the day.
  final DateTime date;
  final WeatherCondition condition;
  final double temperatureMax;
  final double temperatureMin;
  final double feelsLikeMax;
  final DateTime sunrise;
  final DateTime sunset;

  /// Null if the API has no value for this day.
  final double? uvIndexMax;

  /// In millimetres.
  final double precipitationSum;

  /// In kilometres per hour.
  final double windSpeedMax;

  /// Like the values of an hour.
  final double? windGustsMax;
  final double? windDirection;

  /// In percent.
  final int humidityMean;

  static List<DailyWeather> listFromJson(Map<String, dynamic> json) => [
    for (var i = 0; i < (json['time'] as List).length; i++)
      DailyWeather(
        date: _parseTime('${json['time'][i]}T00:00'),
        condition: WeatherCondition.fromCode(json['weather_code'][i] as int),
        temperatureMax: (json['temperature_2m_max'][i] as num).toDouble(),
        temperatureMin: (json['temperature_2m_min'][i] as num).toDouble(),
        feelsLikeMax: (json['apparent_temperature_max'][i] as num).toDouble(),
        sunrise: _parseTime(json['sunrise'][i] as String),
        sunset: _parseTime(json['sunset'][i] as String),
        uvIndexMax: (json['uv_index_max'][i] as num?)?.toDouble(),
        precipitationSum:
            (json['precipitation_sum'][i] as num?)?.toDouble() ?? 0,
        windSpeedMax: (json['wind_speed_10m_max'][i] as num).toDouble(),
        windGustsMax: (json['wind_gusts_10m_max']?[i] as num?)?.toDouble(),
        windDirection: (json['wind_direction_10m_dominant']?[i] as num?)
            ?.toDouble(),
        humidityMean: (json['relative_humidity_2m_mean'][i] as num).round(),
      ),
  ];

  static Map<String, dynamic> listToJson(List<DailyWeather> days) => {
    'time': [for (final day in days) _formatTime(day.date).substring(0, 10)],
    'weather_code': [for (final day in days) day.condition.code],
    'temperature_2m_max': [for (final day in days) day.temperatureMax],
    'temperature_2m_min': [for (final day in days) day.temperatureMin],
    'apparent_temperature_max': [for (final day in days) day.feelsLikeMax],
    'sunrise': [for (final day in days) _formatTime(day.sunrise)],
    'sunset': [for (final day in days) _formatTime(day.sunset)],
    'uv_index_max': [for (final day in days) day.uvIndexMax],
    'precipitation_sum': [for (final day in days) day.precipitationSum],
    'wind_speed_10m_max': [for (final day in days) day.windSpeedMax],
    'wind_gusts_10m_max': [for (final day in days) day.windGustsMax],
    'wind_direction_10m_dominant': [for (final day in days) day.windDirection],
    'relative_humidity_2m_mean': [for (final day in days) day.humidityMean],
  };
}

DateTime _parseTime(String text) => DateTime.parse('${text}Z');

/// Like 2026-12-23T08:15.
String _formatTime(DateTime time) => time.toIso8601String().substring(0, 16);
