import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/moon.dart';

void main() {
  // Published by the US Naval Observatory, except for the last two, which are
  // examples in "Astronomical Algorithms" by Jean Meeus.
  test('is right about the published phases', () {
    for (final (moment, angle) in [
      (DateTime.utc(2024, 1, 11, 11, 57), 0),
      (DateTime.utc(2024, 1, 18, 3, 53), 90),
      (DateTime.utc(2024, 1, 25, 17, 54), 180),
      (DateTime.utc(2024, 2, 2, 23, 18), 270),
      (DateTime.utc(2024, 4, 8, 18, 21), 0),
      (DateTime.utc(2024, 12, 15, 9, 2), 180),
      (DateTime.utc(2025, 3, 14, 6, 55), 180),
      (DateTime.utc(2025, 3, 29, 10, 58), 0),
      (DateTime.utc(2026, 8, 12, 17, 37), 0),
      (DateTime.utc(1977, 2, 18, 3, 36), 0),
      (DateTime.utc(2044, 1, 21, 23, 47), 270),
    ]) {
      final difference = (Moon.at(moment).angle - angle + 180) % 360 - 180;
      expect(difference.abs(), lessThan(1), reason: '$moment');
    }
  });

  test('names all phases in order', () {
    final phases = <MoonPhase>[];
    for (var angle = 0.0; angle < 353; angle++) {
      final phase = Moon(angle).phase;
      if (phases.isEmpty || phases.last != phase) phases.add(phase);
    }
    expect(phases, MoonPhase.values);
    expect(const Moon(359).phase, MoonPhase.newMoon);
    expect(const Moon(90).isWaxing, isTrue);
    expect(const Moon(270).isWaxing, isFalse);
  });
}
