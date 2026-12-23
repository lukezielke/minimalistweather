import 'package:flutter/material.dart';

import 'methods/get_city.dart';
import 'methods/get_position.dart';
import 'methods/get_weather.dart';
import 'models/weather.dart';
import 'screens/details.dart';
import 'screens/forecast.dart';
import 'screens/start.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _maxAge = Duration(minutes: 10);

  late Future<String> _city;
  late Future<Weather> _weather;
  bool _loading = false;

  /// When the current data finished loading, or null if loading it failed.
  DateTime? _loadedAt;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _loading = true;
    final position = getCurrentPosition();
    _city = position.then(getCity);
    _weather = position.then(getWeather);
    try {
      await Future.wait([_city, _weather]);
      _loadedAt = DateTime.now();
    } catch (_) {
      // The screens show the error; the next page change tries again.
      _loadedAt = null;
    } finally {
      _loading = false;
    }
  }

  void _refreshIfStale() {
    if (_loading) return;
    final loadedAt = _loadedAt;
    if (loadedAt == null || DateTime.now().difference(loadedAt) > _maxAge) {
      setState(() {
        _load();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      body: PageView(
        physics: const CustomPageViewScrollPhysics(),
        scrollDirection: Axis.vertical,
        onPageChanged: (_) => _refreshIfStale(),
        children: [
          Start(city: _city, weather: _weather),
          Details(weather: _weather),
          Forecast(weather: _weather),
        ],
      ),
    );
  }
}

/// Gives page changes a slightly softer landing than the default spring.
class CustomPageViewScrollPhysics extends ScrollPhysics {
  const CustomPageViewScrollPhysics({super.parent});

  @override
  CustomPageViewScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return CustomPageViewScrollPhysics(parent: buildParent(ancestor));
  }

  // Originally mass: 20, stiffness: 30, damping: 0.5. Flutter 3.32 corrected
  // its formula for underdamped springs (flutter/flutter#165017), which would
  // make those values oscillate for minutes. These produce the original motion.
  @override
  SpringDescription get spring =>
      const SpringDescription(mass: 1, stiffness: 26.5, damping: 10);
}
