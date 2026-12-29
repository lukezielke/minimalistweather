# Minimalist Weather

[![CI](https://github.com/lukezielke/minimalistweather/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/lukezielke/minimalistweather/actions/workflows/ci.yml)

A minimalist weather app written in Flutter.

<p align="center">
  <img src="docs/sun.png" width="23%" alt="Lisbon, 28°, yellow background. Sunny and dry for the rest of the day.">
  <img src="docs/rain.png" width="23%" alt="Hamburg, 10°, grey-blue background. Rain until four, then cloudy. Take an umbrella.">
  <img src="docs/snow.png" width="23%" alt="Zermatt, minus 2°, almost white background. Snow until six tonight, then cloudy. It feels like minus seven, so dress warmly.">
  <img src="docs/night.png" width="23%" alt="Reykjavík, 3°, dark blue background. A clear, dry night.">
</p>

The first screen shows only the temperature and the weather in one or two sentences. The background colour tells the weather and whether it is day or night.

## Every hour has its colour

<p align="center">
  <img src="docs/hours.webp" width="30%" alt="A finger moves along the next 24 hours, and the background fades from sunny yellow to a thunderstorm, a clear night and back.">
  <img src="docs/days.png" width="30%" alt="The days ahead, today's details and the arc of the sun.">
  <img src="docs/day.png" width="30%" alt="A single day with its temperatures, hours and details.">
</p>

Scroll down for the next 24 hours. Slide along the curve, and the background fades to the weather of that hour.

In Germany, the first screen also tells about official warnings, such as gales or icy roads. Tap one to read what the Deutscher Wetterdienst says. The app only checks about once an hour in the background and doesn't send an alarm, so it can't replace a warning app such as NINA.

Below are the days ahead, today's details, and an arc with the sun by day or the moon in its current phase by night. Tap a day to see all about it.

Swipe sideways to switch between your location and your saved cities. Tap the name of the city to add or remove some, and hold one to move it. They are only stored on your device, together with their last forecast, which is shown right away until a new one has loaded.

The app speaks English and German. The language and the units can be picked on the settings page.

## Widget and morning message

<p align="center">
  <img src="docs/widget.png" width="420" alt="Home screen widget: Lisboa, 15°, light blue. Partly cloudy and dry for the rest of the day.">
</p>

On Android, the settings page, below the list of cities, also offers a home screen widget and a morning message about the day. Both show the weather at your location and update about once an hour.

If you allow it, they follow you while the app is closed. For that, your position is stored within about a kilometre, only on your device, without a backup, and only while one of them is on.

## Download

Get the APK for Android from the [latest release](https://github.com/lukezielke/minimalistweather/releases/latest) and open it on your phone. Android asks once whether your browser or file manager may install apps.

## Credits

The weather, air quality and city search come from [Open-Meteo](https://open-meteo.com), which needs no API key. The official warnings come from the [Deutscher Wetterdienst](https://www.dwd.de) through [Bright Sky](https://brightsky.dev), which is only asked for places in or near Germany, with the position rounded to about a kilometre. The font is [Newsreader](https://github.com/productiontype/Newsreader), under the SIL Open Font License.

## Development

Requires Flutter 3.47 or newer. The app supports Android and iOS.

```sh
flutter pub get
flutter run

flutter analyze
flutter test
```

After changing the splash screen settings in `pubspec.yaml`, run `flutter pub run flutter_native_splash:create`.

To release a version, set it in `pubspec.yaml`, for example `1.2.0+10200` (the number after the plus is major × 10000 + minor × 100 + patch), and push it to `main`. Then push the tag `v1.2.0`, and GitHub checks, builds and publishes it.

The labels are in `lib/l10n`, and the sentences about the weather in `lib/text`.

The screenshots in `docs` show sample weather, except for the widget.
