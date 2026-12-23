import 'dart:developer';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Returns the name of the city at [position], or of the surrounding region
/// for places that don't belong to a city.
///
/// Returns an empty string if the lookup fails: the weather is still useful
/// without a name.
Future<String> fetchCityName(Position position) async {
  try {
    final placemarks = await Geocoding()
        .placemarkFromCoordinates(position.latitude, position.longitude)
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
