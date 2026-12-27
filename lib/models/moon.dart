import 'dart:math' as math;

enum MoonPhase {
  newMoon,
  waxingCrescent,
  firstQuarter,
  waxingGibbous,
  fullMoon,
  waningGibbous,
  lastQuarter,
  waningCrescent,
}

/// How the moon looks from the earth.
class Moon {
  const Moon(this.angle);

  /// Calculated as in "Astronomical Algorithms" by Jean Meeus, chapter 48,
  /// which is right to about an hour.
  factory Moon.at(DateTime moment) {
    final days =
        moment.millisecondsSinceEpoch / Duration.millisecondsPerDay - 10957.5;
    final t = days / 36525; // Centuries since 2000.
    const degree = math.pi / 180;
    final elongation = 297.8501921 + 445267.1114034 * t;
    final d = elongation * degree;
    final sun = (357.5291092 + 35999.0502909 * t) * degree;
    final moon = (134.9633964 + 477198.8675055 * t) * degree;
    return Moon(
      (elongation +
              6.289 * math.sin(moon) -
              2.1 * math.sin(sun) +
              1.274 * math.sin(2 * d - moon) +
              0.658 * math.sin(2 * d) +
              0.214 * math.sin(2 * moon) +
              0.11 * math.sin(d)) %
          360,
    );
  }

  /// From the sun, in degrees: 0 is a new moon and 180 a full moon.
  final double angle;

  bool get isWaxing => angle < 180;

  /// The named moments count for about half a day before and after them.
  MoonPhase get phase {
    const near = 7;
    final quarter = (angle / 90).round();
    if ((angle - quarter * 90).abs() <= near) {
      return const [
        MoonPhase.newMoon,
        MoonPhase.firstQuarter,
        MoonPhase.fullMoon,
        MoonPhase.lastQuarter,
      ][quarter % 4];
    }
    return const [
      MoonPhase.waxingCrescent,
      MoonPhase.waxingGibbous,
      MoonPhase.waningGibbous,
      MoonPhase.waningCrescent,
    ][angle ~/ 90];
  }
}
