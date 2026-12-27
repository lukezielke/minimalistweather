/// A failure with a [message] that can be shown to the user.
class WeatherException implements Exception {
  const WeatherException(this.message, {this.settings});

  final String message;

  /// Where the user can solve the problem, if that is in the system settings.
  final SettingsPage? settings;

  @override
  String toString() => 'WeatherException: $message';
}

enum SettingsPage { location, app }
