/// Plants with a pollen forecast, and from which amount it is high, in grains
/// per cubic metre. The limits follow what pollen services commonly use.
enum Plant {
  alder('alder_pollen', 100),
  birch('birch_pollen', 100),
  olive('olive_pollen', 200),
  grass('grass_pollen', 50),
  mugwort('mugwort_pollen', 30),
  ragweed('ragweed_pollen', 30);

  const Plant(this.key, this.highFrom);

  /// The name of the value in the Open-Meteo API.
  final String key;
  final double highFrom;
}

/// The air in the coming days, from the Open-Meteo Air Quality API.
///
/// The times are local times stored as UTC, like in the weather forecast.
class AirQuality {
  const AirQuality(this.hours);

  factory AirQuality.fromJson(Map<String, dynamic> json) => AirQuality([
    for (final (i, time) in (json['time'] as List).indexed)
      (
        time: DateTime.parse('${time}Z'),
        index: (json['european_aqi']?[i] as num?)?.toDouble(),
        pollen: {
          for (final plant in Plant.values)
            plant: ?(json[plant.key]?[i] as num?)?.toDouble(),
        },
      ),
  ]);

  Map<String, dynamic> toJson() => {
    'time': [
      for (final hour in hours) hour.time.toIso8601String().substring(0, 16),
    ],
    'european_aqi': [for (final hour in hours) hour.index],
    for (final plant in Plant.values)
      plant.key: [for (final hour in hours) hour.pollen[plant]],
  };

  /// The index is the European Air Quality Index. There are no pollen values
  /// outside of Europe.
  final List<({DateTime time, double? index, Map<Plant, double> pollen})> hours;

  /// The part from [localTime] on that is worth telling, or null if the
  /// forecast doesn't reach that far.
  ({bool isPoorNow, Plant? highPollen})? next12Hours(DateTime localTime) {
    final next = hours
        .where(
          (hour) => hour.time.add(const Duration(hours: 1)).isAfter(localTime),
        )
        .take(12)
        .toList();
    if (next.isEmpty) return null;

    // The plant that is furthest above its limit.
    Plant? worst;
    var worstRatio = 1.0;
    for (final hour in next) {
      for (final MapEntry(key: plant, value: amount) in hour.pollen.entries) {
        final ratio = amount / plant.highFrom;
        if (ratio >= worstRatio) (worst, worstRatio) = (plant, ratio);
      }
    }
    // From 60 on, the index is called poor.
    return (isPoorNow: (next.first.index ?? 0) > 60, highPollen: worst);
  }
}
