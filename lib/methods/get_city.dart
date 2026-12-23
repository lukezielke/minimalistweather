import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Returns the name of the city at [position], or of the surrounding region
/// for places that don't belong to a city.
Future<String> getCity(Position position) async {
  final placemarks = await Geocoding().placemarkFromCoordinates(
    position.latitude,
    position.longitude,
  );
  final place = placemarks.firstOrNull;
  final names = [
    place?.locality,
    place?.subAdministrativeArea,
    place?.administrativeArea,
  ];
  return names.nonNulls.firstWhere((name) => name.isNotEmpty, orElse: () => '');
}
