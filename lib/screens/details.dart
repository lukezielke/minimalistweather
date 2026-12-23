import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../methods/convert_weathercode.dart';
import '../models/weather.dart';
import '../widgets/future_content.dart';
import '../widgets/weather_page.dart';
import '../widgets/weather_text.dart';

final _timeFormat = DateFormat('HH:mm');

/// Second page: today's weather, including the next 24 hours.
class Details extends StatelessWidget {
  const Details({super.key, required this.weather});

  final Future<Weather> weather;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return WeatherPage(
      builder: (size) => Column(
        children: [
          SafeArea(
            bottom: false,
            child: Icon(Icons.expand_less, color: Colors.grey[400], size: 28),
          ),
          WeatherText(
            DateFormat('EEEE').format(now),
            size: 20,
            weight: FontWeight.w300,
            color: Colors.grey[500],
          ),
          const SizedBox(height: 30),
          // Gives way if the screen is too small to fit everything.
          Flexible(
            child: SizedBox(
              height: size.height * 0.4,
              width: size.width,
              child: FutureContent(
                future: weather,
                builder: (weather) => Image.asset(
                  convertWeathercode(weather.daily.first.weathercode).imagepath,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          const SizedBox(height: 30),
          SizedBox(
            height: size.height * 0.2,
            child: FutureContent(
              future: weather,
              builder: (weather) {
                final hours = weather.hourlyFrom(now).take(24).toList();
                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.zero,
                  itemExtent: size.width * 0.2,
                  itemCount: hours.length,
                  itemBuilder: (context, index) =>
                      _HourTile(hours[index], imageHeight: size.height * 0.1),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(5, 15, 0, 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final label in const [
                      'Temperature max/min',
                      'Sunrise',
                      'Sunset',
                      'Precipitation',
                      'UV Index',
                    ])
                      WeatherText(label, size: 17, color: Colors.grey[900]),
                  ],
                ),
                const SizedBox(width: 24),
                FutureContent(
                  future: weather,
                  builder: (weather) => _DayValues(weather.daily),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 30),
            child: Icon(Icons.expand_more, color: Colors.grey[400], size: 28),
          ),
        ],
      ),
    );
  }
}

class _HourTile extends StatelessWidget {
  const _HourTile(this.hour, {required this.imageHeight});

  final HourlyWeather hour;
  final double imageHeight;

  @override
  Widget build(BuildContext context) {
    final condition = convertWeathercode(hour.weathercode, isDay: hour.isDay);
    return Column(
      children: [
        WeatherText('${hour.temperature}°', size: 17, color: Colors.grey[700]),
        Flexible(
          child: Image.asset(
            condition.imagepath,
            height: imageHeight,
            width: double.infinity,
            fit: BoxFit.fitWidth,
          ),
        ),
        WeatherText(
          '${hour.precipitationProbability ?? '–'}%',
          size: 16,
          color: Colors.blue[800],
        ),
        WeatherText(
          _timeFormat.format(hour.time),
          size: 16,
          color: Colors.grey[700],
        ),
      ],
    );
  }
}

class _DayValues extends StatelessWidget {
  const _DayValues(this.daily);

  final List<DailyWeather> daily;

  @override
  Widget build(BuildContext context) {
    final [today, tomorrow, ...] = daily;
    // The next 24 hours reach into tomorrow, so the range covers both days.
    final highest = max(today.temperatureMax, tomorrow.temperatureMax);
    final lowest = min(today.temperatureMin, tomorrow.temperatureMin);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final value in [
          '$highest°/$lowest°',
          _timeFormat.format(today.sunrise),
          _timeFormat.format(today.sunset),
          '${today.precipitationSum}mm',
          '${today.uvIndexMax ?? '–'}',
        ])
          WeatherText(value, size: 17, color: Colors.grey[600]),
      ],
    );
  }
}
