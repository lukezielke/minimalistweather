import 'package:flutter/widgets.dart';

import '../models/settings.dart';
import '../services/saved_settings.dart';

/// The current settings. Widgets use [SettingsScope.of] instead, so that they
/// change along.
final appSettings = ValueNotifier(const Settings());

Future<void> changeSettings(Settings settings) {
  appSettings.value = settings;
  return writeSettings(settings);
}

/// Makes [appSettings] available to the widgets below.
class SettingsScope extends InheritedNotifier<ValueNotifier<Settings>> {
  SettingsScope({super.key, required super.child})
    : super(notifier: appSettings);

  /// The defaults if there is no scope, as in most tests.
  static Settings of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<SettingsScope>()
          ?.notifier
          ?.value ??
      const Settings();
}
