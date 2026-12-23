import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/services/saved_places.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../weather_fixture.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('starts without cities', () async {
    expect(await readSavedPlaces(), isEmpty);
  });

  test('keeps the cities and their order', () async {
    await writeSavedPlaces([tokyo, vienna]);

    final places = await readSavedPlaces();

    expect(places, [tokyo, vienna]);
    expect(places.first.toJson(), tokyo.toJson());
  });

  test('ignores a damaged list', () async {
    await SharedPreferencesAsync().setStringList('saved_places', ['{']);

    expect(await readSavedPlaces(), isEmpty);
  });
}
