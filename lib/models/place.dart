/// A city the user can save.
class Place {
  const Place({
    required this.id,
    required this.name,
    required this.region,
    required this.latitude,
    required this.longitude,
  });

  /// Reads a result of the Open-Meteo Geocoding API.
  factory Place.fromSearchResult(Map<String, dynamic> json) {
    final name = json['name'] as String;
    final region = [
      json['admin1'],
      json['country'],
    ].whereType<String>().where((part) => part != name).toSet().join(', ');
    return Place(
      id: json['id'] as int,
      name: name,
      region: region,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }

  factory Place.fromJson(Map<String, dynamic> json) => Place(
    id: json['id'] as int,
    name: json['name'] as String,
    region: json['region'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'region': region,
    'latitude': latitude,
    'longitude': longitude,
  };

  /// The GeoNames ID.
  final int id;
  final String name;

  /// State and country, to tell places with the same name apart.
  final String region;
  final double latitude;
  final double longitude;

  @override
  bool operator ==(Object other) => other is Place && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
