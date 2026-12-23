import 'weather_condition.dart';

/// A forecast as returned by the Open-Meteo API.
class Weather {
  const Weather({required this.hourly, required this.daily});

  factory Weather.fromJson(Map<String, dynamic> json) => Weather(
    hourly: HourlyWeather.listFromJson(json['hourly'] as Map<String, dynamic>),
    daily: DailyWeather.listFromJson(json['daily'] as Map<String, dynamic>),
  );

  /// One entry per hour, starting today at midnight.
  final List<HourlyWeather> hourly;

  /// One entry per day, starting today.
  final List<DailyWeather> daily;

  /// The hourly entries from the hour containing [now] onwards.
  List<HourlyWeather> hourlyFrom(DateTime now) {
    final current = hourly.lastIndexWhere((hour) => !hour.time.isAfter(now));
    return hourly.sublist(current < 0 ? 0 : current);
  }
}

class HourlyWeather {
  const HourlyWeather({
    required this.time,
    required this.temperature,
    required this.precipitationProbability,
    required this.condition,
  });

  final DateTime time;
  final double temperature;

  /// In percent, null if the API has no value for this hour.
  final int? precipitationProbability;
  final WeatherCondition condition;

  static List<HourlyWeather> listFromJson(Map<String, dynamic> json) => [
    for (var i = 0; i < (json['time'] as List).length; i++)
      HourlyWeather(
        time: DateTime.parse(json['time'][i] as String),
        temperature: (json['temperature_2m'][i] as num).toDouble(),
        precipitationProbability: json['precipitation_probability'][i] as int?,
        condition: WeatherCondition.fromCode(
          json['weather_code'][i] as int,
          isDay: json['is_day'][i] == 1,
        ),
      ),
  ];
}

class DailyWeather {
  const DailyWeather({
    required this.date,
    required this.condition,
    required this.temperatureMax,
    required this.temperatureMin,
    required this.sunrise,
    required this.sunset,
    required this.uvIndexMax,
    required this.precipitationSum,
  });

  final DateTime date;
  final WeatherCondition condition;
  final double temperatureMax;
  final double temperatureMin;
  final DateTime sunrise;
  final DateTime sunset;

  /// Null if the API has no value for this day.
  final double? uvIndexMax;

  /// In millimetres.
  final double precipitationSum;

  static List<DailyWeather> listFromJson(Map<String, dynamic> json) => [
    for (var i = 0; i < (json['time'] as List).length; i++)
      DailyWeather(
        date: DateTime.parse(json['time'][i] as String),
        condition: WeatherCondition.fromCode(json['weather_code'][i] as int),
        temperatureMax: (json['temperature_2m_max'][i] as num).toDouble(),
        temperatureMin: (json['temperature_2m_min'][i] as num).toDouble(),
        sunrise: DateTime.parse(json['sunrise'][i] as String),
        sunset: DateTime.parse(json['sunset'][i] as String),
        uvIndexMax: (json['uv_index_max'][i] as num?)?.toDouble(),
        precipitationSum: (json['precipitation_sum'][i] as num).toDouble(),
      ),
  ];
}
