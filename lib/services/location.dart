import 'dart:async';

import 'package:clock/clock.dart';
import 'package:geolocator/geolocator.dart';

import '../models/weather_exception.dart';

/// A position this old is still in the same city for most people.
const _maxAge = Duration(minutes: 15);

/// Returns the device's position, asking for permission if necessary.
Future<Position> determinePosition() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const WeatherException(
      'Location services are disabled.',
      settings: SettingsPage.location,
    );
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
      settings: SettingsPage.app,
    );
  }

  final last = await Geolocator.getLastKnownPosition();
  if (last != null && clock.now().difference(last.timestamp) < _maxAge) {
    return last;
  }

  try {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        // Within a few hundred metres, which is quick and plenty for weather.
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 30),
      ),
    );
  } on TimeoutException {
    throw const WeatherException('Your location could not be determined.');
  }
}

/// Opens the settings that help with a [WeatherException].
Future<void> openSettings(SettingsPage page) => switch (page) {
  SettingsPage.location => Geolocator.openLocationSettings(),
  SettingsPage.app => Geolocator.openAppSettings(),
};
