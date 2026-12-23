import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../models/weather.dart';
import '../models/weather_report.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/weather_text.dart';

/// First page: the current weather.
class CurrentPage extends StatelessWidget {
  const CurrentPage({super.key, required this.report});

  final WeatherReport report;

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      builder: (size) => Container(
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0x4d9e9e9e)),
        ),
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: FutureBuilder(
                future: report.city,
                initialData: '',
                builder: (context, snapshot) => WeatherText(
                  snapshot.data ?? '',
                  size: 18,
                  weight: FontWeight.w300,
                  color: Colors.grey[500],
                ),
              ),
            ),
            Expanded(
              child: _CurrentWeather(
                report.weather.hourlyFrom(clock.now()).first,
                size: size,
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
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Align(
              alignment: const Alignment(0.7, -0.7),
              child: Image.asset(
                current.condition.imagePath,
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
            current.condition.description,
            size: 30,
            weight: FontWeight.w300,
            color: Colors.grey[500],
          ),
        ),
      ],
    );
  }
}
