import 'dart:developer';
import 'dart:ui';

import 'package:geocoding/geocoding.dart';

/// Returns the name of the city at this position, or of the surrounding region
/// for places that don't belong to a city.
///
/// Returns an empty string if the lookup fails: the weather is still useful
/// without a name.
Future<String> fetchCityName(
  double latitude,
  double longitude, {
  Locale? locale,
}) async {
  try {
    final placemarks = await Geocoding()
        .placemarkFromCoordinates(latitude, longitude, locale: locale)
        .timeout(const Duration(seconds: 10));
    final place = placemarks.firstOrNull;
    final names = [
      place?.locality,
      place?.subAdministrativeArea,
      place?.administrativeArea,
    ];
    return names.nonNulls.firstWhere(
      (name) => name.isNotEmpty,
      orElse: () => '',
    );
  } on Exception catch (error, stackTrace) {
    log('City lookup failed', error: error, stackTrace: stackTrace);
    return '';
  }
}
