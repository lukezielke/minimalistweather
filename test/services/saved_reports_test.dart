import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/services/saved_places.dart';
import 'package:minimal_weather/services/saved_reports.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../weather_fixture.dart';

void main() {
  final loadedAt = DateTime.utc(2026, 12, 23, 12, 34, 56);
  final json = weatherJson(
    DateTime(2026, 12, 23),
    utcOffset: const Duration(hours: 9),
    codes: during(95, [(3, 9)]),
    temperatures: {5: -3.7},
  );
  // The API has no values for some hours and days.
  (json['hourly']['precipitation_probability'] as List)[7] = null;
  (json['daily']['uv_index_max'] as List)[6] = null;
  final SavedReport report = (
    city: 'Tokyo',
    weather: weatherOf(json),
    loadedAt: loadedAt,
  );

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('starts empty', () async {
    final saved = await readSavedState();
    expect(saved.places, isEmpty);
    expect(saved.reports, isEmpty);
  });

  test('keeps forecasts unchanged', () async {
    await writeSavedPlaces([tokyo]);
    await writeSavedReport(tokyo, report);
    await writeSavedReport(null, (
      city: '',
      weather: report.weather,
      loadedAt: loadedAt,
    ));

    final saved = await readSavedState();

    expect(saved.places, [tokyo]);
    expect(saved.reports.keys, {null, tokyo.id});
    final read = saved.reports[tokyo.id]!;
    expect(read.city, 'Tokyo');
    expect(read.loadedAt, loadedAt);
    expect(read.weather.toJson(), {...json, 'is_southern': false});
  });

  test('deletes forecasts', () async {
    await writeSavedPlaces([tokyo]);
    await writeSavedReport(tokyo, report);
    await writeSavedReport(tokyo, null);

    expect((await readSavedState()).reports, isEmpty);
    expect(await SharedPreferencesAsync().getKeys(), {'saved_places'});
  });

  test('ignores only the damaged forecast', () async {
    await writeSavedPlaces([tokyo, vienna]);
    await writeSavedReport(vienna, report);
    await SharedPreferencesAsync().setString('report_${tokyo.id}', '{"city":');

    final saved = await readSavedState();

    expect(saved.places, hasLength(2));
    expect(saved.reports.keys, [vienna.id]);
  });
}
