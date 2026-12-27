import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/settings.dart';
import 'package:minimal_weather/state/app_settings.dart';

/// Runs all tests with the default settings, on a phone with 24-hour times.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    appSettings.value = const Settings();
    binding.platformDispatcher.alwaysUse24HourFormatTestValue = true;
  });
  await testMain();
}
