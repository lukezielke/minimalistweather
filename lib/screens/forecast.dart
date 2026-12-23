import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../methods/convert_weathercode.dart';
import '../models/weather.dart';
import '../widgets/future_content.dart';
import '../widgets/weather_page.dart';
import '../widgets/weather_text.dart';

/// Third page: the six days after today.
class Forecast extends StatelessWidget {
  const Forecast({super.key, required this.weather});

  final Future<Weather> weather;

  @override
  Widget build(BuildContext context) {
    return WeatherPage(
      builder: (size) => Column(
        children: [
          const SafeArea(
            bottom: false,
            child: Icon(Icons.expand_less, color: Color(0xff212435), size: 24),
          ),
          Expanded(
            child: FutureContent(
              future: weather,
              builder: (weather) => Column(
                children: [
                  for (final day in weather.daily.skip(1))
                    Flexible(
                      child: SizedBox(
                        height: size.height * 0.15,
                        child: _DayRow(day),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow(this.day);

  final DailyWeather day;

  @override
  Widget build(BuildContext context) {
    final condition = convertWeathercode(day.weathercode);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 20, 0, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WeatherText(
                  DateFormat('EEEE').format(day.date),
                  size: 20,
                  weight: FontWeight.w500,
                  color: Colors.grey[800],
                ),
                Flexible(
                  child: WeatherText(
                    condition.text,
                    size: 20,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 40),
            child: Image.asset(condition.imagepath, fit: BoxFit.cover),
          ),
        ),
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.only(top: 25),
            child: Column(
              children: [
                WeatherText(
                  '${day.temperatureMax}°/${day.temperatureMin}°',
                  size: 17,
                  color: Colors.grey[600],
                ),
                WeatherText(
                  '${day.precipitationSum}mm',
                  size: 17,
                  color: Colors.blue[800],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
