import 'package:minimal_weather/models/place.dart';
import 'package:minimal_weather/models/weather.dart';

const vienna = Place(
  id: 1,
  name: 'Vienna',
  region: 'Austria',
  latitude: 48.2,
  longitude: 16.4,
);
const tokyo = Place(
  id: 2,
  name: 'Tokyo',
  region: 'Japan',
  latitude: 35.7,
  longitude: 139.7,
);

/// An Open-Meteo response with seven days of data, starting at [today].
///
/// It is cloudy and 10 degrees unless [codes] or [temperatures] say otherwise.
/// They are keyed by the hours since the start of [today]. The sun is up from
/// 8 to 16.
Map<String, dynamic> weatherJson(
  DateTime today, {
  Duration utcOffset = Duration.zero,
  Map<int, int> codes = const {},
  int otherCode = 3,
  Map<int, double> temperatures = const {},
  Map<int, int> dailyCodes = const {},
  double feelsLike = 8,
  double windSpeed = 12,
  double? windGusts = 20,
  double? windDirection = 270,
  double uvIndex = 0.8,
  double precipitation = 1.2,
  Map<int, double> temperaturesMax = const {},
}) {
  final midnight = DateTime.utc(today.year, today.month, today.day);
  String iso(DateTime time) => time.toIso8601String().substring(0, 16);
  String at(int day, int hour, [int minute = 0]) =>
      iso(midnight.add(Duration(days: day, hours: hour, minutes: minute)));
  List<T> hourly<T>(T Function(int i) value) => List.generate(168, value);
  List<T> daily<T>(T Function(int i) value) => List.generate(7, value);

  return {
    'utc_offset_seconds': utcOffset.inSeconds,
    'hourly': <String, dynamic>{
      'time': hourly((i) => at(0, i)),
      'temperature_2m': hourly<num>((i) => temperatures[i] ?? 10),
      'apparent_temperature': hourly<num>((_) => feelsLike),
      'precipitation': hourly<num?>(
        (i) => codes.containsKey(i) ? precipitation : 0,
      ),
      'precipitation_probability': hourly<int?>(
        (i) => codes.containsKey(i) ? 80 : 5,
      ),
      'relative_humidity_2m': hourly<num>((_) => 70),
      'wind_speed_10m': hourly<num>((_) => windSpeed),
      'wind_gusts_10m': hourly<num?>((_) => windGusts),
      'wind_direction_10m': hourly<num?>((_) => windDirection),
      'weather_code': hourly((i) => codes[i] ?? otherCode),
      'is_day': hourly((i) => i % 24 >= 8 && i % 24 < 16 ? 1 : 0),
    },
    'daily': <String, dynamic>{
      'time': daily((i) => at(i, 0).substring(0, 10)),
      'weather_code': daily((i) => dailyCodes[i] ?? otherCode),
      'temperature_2m_max': daily<num>((i) => temperaturesMax[i] ?? i + 20.4),
      'temperature_2m_min': daily<num>((i) => i - 5.3),
      'apparent_temperature_max': daily<num>((_) => feelsLike),
      'sunrise': daily((i) => at(i, 8, 15)),
      'sunset': daily((i) => at(i, 15, 55)),
      'uv_index_max': daily<num?>((_) => uvIndex),
      'precipitation_sum': daily<num?>((_) => precipitation),
      'wind_speed_10m_max': daily<num>((_) => windSpeed),
      'wind_gusts_10m_max': daily<num?>((_) => windGusts),
      'wind_direction_10m_dominant': daily<num?>((_) => windDirection),
      'relative_humidity_2m_mean': daily<num>((_) => 72),
    },
    'minutely_15': <String, dynamic>{
      'time': <String>[],
      'precipitation': <num>[],
    },
  };
}

/// The hours in [ranges], from inclusive to exclusive, all with [code].
Map<int, int> during(int code, List<(int, int)> ranges) => {
  for (final (from, to) in ranges)
    for (var hour = from; hour < to; hour++) hour: code,
};

Weather weatherOf(Map<String, dynamic> json) => Weather.fromJson(json);
