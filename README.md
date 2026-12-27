# Minimalist Weather

A minimalist weather app written in Flutter. This is my first Flutter app, so don't expect it to be any rocket science ;)

The first screen shows only the temperature and the weather in one or two sentences. The background colour tells the weather and whether it is day or night. Scroll down for the next 24 hours, the days ahead and more details, or tap a day to see all about it.

Swipe sideways to switch between your location and your saved cities. Tap the name of the city to add or remove some, and hold one to move it. They are only stored on your device, together with their last forecast, which is shown right away until a new one has loaded.

The app speaks English and German. The language and the units can be picked on the settings page, below the list of cities. The texts are in `lib/l10n`, and the sentences about the weather in `lib/text`.

The weather, air quality and city search come from [Open-Meteo](https://open-meteo.com), which needs no API key. The font is [Newsreader](https://github.com/productiontype/Newsreader), under the SIL Open Font License.

## Development

Requires Flutter 3.47 or newer. The app supports Android and iOS.

```sh
flutter pub get
flutter run

flutter analyze
flutter test
```

After changing the splash screen settings in `pubspec.yaml`, run `flutter pub run flutter_native_splash:create`.
