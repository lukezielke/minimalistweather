import 'package:flutter/material.dart';

import '../methods/convert_weathercode.dart';
import '../models/weather.dart';
import '../widgets/future_content.dart';
import '../widgets/weather_page.dart';
import '../widgets/weather_text.dart';

/// First page: the current weather.
class Start extends StatelessWidget {
  const Start({super.key, required this.city, required this.weather});

  final Future<String> city;
  final Future<Weather> weather;

  @override
  Widget build(BuildContext context) {
    return WeatherPage(
      builder: (size) => Container(
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0x4d9e9e9e)),
        ),
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: FutureContent(
                future: city,
                builder: (city) => WeatherText(
                  city,
                  size: 18,
                  weight: FontWeight.w300,
                  color: Colors.grey[500],
                ),
              ),
            ),
            Expanded(
              child: FutureContent(
                future: weather,
                builder: (weather) => _CurrentWeather(
                  weather.hourlyFrom(DateTime.now()).first,
                  size: size,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Icon(Icons.expand_more, color: Colors.grey[400], size: 28),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrentWeather extends StatelessWidget {
  const _CurrentWeather(this.current, {required this.size});

  final HourlyWeather current;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final condition = convertWeathercode(
      current.weathercode,
      isDay: current.isDay,
    );
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Align(
              alignment: const Alignment(0.7, -0.7),
              child: Image.asset(
                condition.imagepath,
                height: size.height * 0.45,
                width: size.width * 0.7,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
        const SizedBox(height: 100),
        Align(
          alignment: const Alignment(-0.77, 0),
          child: WeatherText(
            '${current.temperature}°',
            size: 70,
            weight: FontWeight.w300,
            color: Colors.grey[700],
          ),
        ),
        Align(
          alignment: const Alignment(-0.7, 0),
          child: WeatherText(
            condition.text,
            size: 30,
            weight: FontWeight.w300,
            color: Colors.grey[500],
          ),
        ),
      ],
    );
  }
}
