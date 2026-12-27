import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/settings.dart';
import 'package:minimal_weather/services/saved_settings.dart';
import 'package:minimal_weather/text/units.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('starts in English with metric units', () async {
    expect((await readSettings()).toJson(), {
      'language': 'en',
      'fahrenheit': false,
      'miles': false,
      'inches': false,
      'message_minutes': null,
    });
  });

  test('keeps the settings', () async {
    const settings = Settings(
      language: Language.german,
      units: Units(isFahrenheit: true, isInches: true),
      messageMinutes: 435,
    );
    await writeSettings(settings);
    expect((await readSettings()).toJson(), settings.toJson());
  });

  test('ignores broken settings', () async {
    await SharedPreferencesAsync().setString('settings', 'broken');
    expect((await readSettings()).language, Language.english);
  });
}
