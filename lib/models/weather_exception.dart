/// A failure that is explained to the user.
class WeatherException implements Exception {
  const WeatherException(this.failure);

  final Failure failure;

  @override
  String toString() => 'WeatherException: ${failure.name}';
}

enum Failure {
  locationOff(settings: SettingsPage.location),
  locationDenied,
  locationBlocked(settings: SettingsPage.app),
  noPosition,
  serviceDown,
  offline;

  const Failure({this.settings});

  /// Where the user can solve the problem, if that is in the system settings.
  final SettingsPage? settings;
}

enum SettingsPage { location, app }
