import 'dart:convert';
import 'dart:developer';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/settings.dart';

const _key = 'settings';

Future<Settings> readSettings() async {
  try {
    final text = await SharedPreferencesAsync().getString(_key);
    if (text == null) return const Settings();
    return Settings.fromJson(jsonDecode(text) as Map<String, dynamic>);
  } catch (error, stackTrace) {
    log('Reading the settings failed', error: error, stackTrace: stackTrace);
    return const Settings();
  }
}

Future<void> writeSettings(Settings settings) async {
  try {
    await SharedPreferencesAsync().setString(
      _key,
      jsonEncode(settings.toJson()),
    );
  } catch (error, stackTrace) {
    log('Saving the settings failed', error: error, stackTrace: stackTrace);
  }
}
