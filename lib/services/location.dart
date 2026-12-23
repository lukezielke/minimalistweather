import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../models/weather_exception.dart';

/// Returns the device's position, asking for permission if necessary.
Future<Position> determinePosition() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const WeatherException('Location services are disabled.');
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw const WeatherException('Location permissions are denied.');
  }
  if (permission == LocationPermission.deniedForever) {
    throw const WeatherException(
      'Location permissions are permanently denied. '
      'You can allow them in the system settings.',
    );
  }

  try {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        timeLimit: Duration(seconds: 30),
      ),
    );
  } on TimeoutException {
    throw const WeatherException('Your location could not be determined.');
  }
}
