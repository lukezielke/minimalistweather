import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/l10n/app_localizations_de.dart';
import 'package:minimal_weather/l10n/app_localizations_en.dart';
import 'package:minimal_weather/text/formats.dart';
import 'package:minimal_weather/text/units.dart';
import 'package:minimal_weather/widgets/fact_grid.dart';

void main() {
  Fact wind(
    double speed, {
    double? direction,
    double? gusts,
    bool german = false,
  }) => windFact(
    german ? AppLocalizationsDe() : AppLocalizationsEn(),
    Formats(
      languageCode: german ? 'de' : 'en',
      units: Units.metric,
      uses24Hours: true,
    ),
    speed,
    direction: direction,
    gusts: gusts,
  );

  test('the wind is named after where it comes from', () {
    for (final (degrees, english, german) in [
      (0.0, 'North wind', 'Nordwind'),
      (22.0, 'North wind', 'Nordwind'),
      (23.0, 'North-east wind', 'Nordostwind'),
      (270.0, 'West wind', 'Westwind'),
      (337.0, 'North-west wind', 'Nordwestwind'),
      (338.0, 'North wind', 'Nordwind'),
      (360.0, 'North wind', 'Nordwind'),
    ]) {
      expect(wind(12, direction: degrees).label, english);
      expect(wind(12, direction: degrees, german: true).label, german);
    }
    expect(wind(12).label, 'Wind');
    expect(wind(0.4, direction: 90).label, 'Wind');
  });

  test('only strong gusts are mentioned', () {
    expect(wind(12).note, isNull);
    expect(wind(12, gusts: 49).note, isNull);
    expect(wind(12, gusts: 50).note, 'Gusts 50 km/h');
    expect(wind(12, gusts: 67, german: true).note, 'Böen 67 km/h');
  });
}
