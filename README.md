# Minimalist Weather

A minimalist weather app written in Flutter. This is my first Flutter app, so don't expect it to be any rocket science ;)

It has three pages, one below the other: the current weather at your location, today in detail with the next 24 hours, and the six days after that. The weather data comes from [Open-Meteo](https://open-meteo.com), which needs no API key.

## Code

- `lib/pages`: `HomePage` loads the weather and keeps it fresh; the other pages only display it.
- `lib/services`: location, city name and the Open-Meteo request, combined by `loadWeatherReport`.
- `lib/models`: the data the pages show, including the table of weather codes.
- `lib/widgets`: building blocks shared by the pages.

## Development

Requires Flutter 3.47 or newer. The app supports Android and iOS.

```sh
flutter pub get
flutter run

flutter analyze
flutter test
```

After changing the splash screen settings in `pubspec.yaml`, run `dart run flutter_native_splash:create`.
