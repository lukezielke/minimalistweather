import 'dart:convert';
import 'dart:developer';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/place.dart';
import '../models/weather.dart';
import 'saved_places.dart';

/// The last forecast of a place, to show while a new one is loading.
///
/// The [city] is empty if its name is unknown.
typedef SavedReport = ({String city, Weather weather, DateTime loadedAt});

/// Everything the app remembers. The key of [reports] is the ID of the place,
/// or null for the current location.
typedef SavedState = ({List<Place> places, Map<int?, SavedReport> reports});

String _keyOf(int? id) => 'report_${id ?? 'location'}';

Future<SavedState> readSavedState() async {
  final places = await readSavedPlaces();
  final ids = [null, for (final place in places) place.id];
  final reports = await Future.wait(ids.map(readSavedReport));
  return (
    places: places,
    reports: {for (final (i, id) in ids.indexed) id: ?reports[i]},
  );
}

/// Reads the forecast of the place with this [id], or of the current location
/// if that is null.
Future<SavedReport?> readSavedReport(int? id) async {
  try {
    final text = await SharedPreferencesAsync().getString(_keyOf(id));
    if (text == null) return null;
    final json = jsonDecode(text) as Map<String, dynamic>;
    return (
      city: json['city'] as String,
      weather: Weather.fromJson(json['weather'] as Map<String, dynamic>),
      loadedAt: DateTime.parse(json['loaded_at'] as String),
    );
  } catch (error, stackTrace) {
    // It is loaded again anyway.
    log('Reading a forecast failed', error: error, stackTrace: stackTrace);
    return null;
  }
}

/// Stores the [report] of [place], or of the current location if that is null.
/// Without a [report], the stored one is deleted.
Future<void> writeSavedReport(Place? place, SavedReport? report) async {
  final key = _keyOf(place?.id);
  try {
    if (report == null) {
      await SharedPreferencesAsync().remove(key);
      return;
    }
    await SharedPreferencesAsync().setString(
      key,
      jsonEncode({
        'city': report.city,
        'weather': report.weather.toJson(),
        'loaded_at': report.loadedAt.toUtc().toIso8601String(),
      }),
    );
  } catch (error, stackTrace) {
    log('Saving a forecast failed', error: error, stackTrace: stackTrace);
  }
}
