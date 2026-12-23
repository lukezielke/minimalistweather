import 'dart:convert';
import 'dart:developer';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/place.dart';

const _key = 'saved_places';

/// Reads the cities the user saved on this device.
Future<List<Place>> readSavedPlaces() async {
  try {
    final entries = await SharedPreferencesAsync().getStringList(_key);
    return [
      for (final entry in entries ?? const <String>[])
        Place.fromJson(jsonDecode(entry) as Map<String, dynamic>),
    ];
  } catch (error, stackTrace) {
    // Without the list, the app still works for the current location.
    log('Reading the cities failed', error: error, stackTrace: stackTrace);
    return [];
  }
}

Future<void> writeSavedPlaces(List<Place> places) async {
  try {
    await SharedPreferencesAsync().setStringList(_key, [
      for (final place in places) jsonEncode(place.toJson()),
    ]);
  } catch (error, stackTrace) {
    log('Saving the cities failed', error: error, stackTrace: stackTrace);
  }
}
