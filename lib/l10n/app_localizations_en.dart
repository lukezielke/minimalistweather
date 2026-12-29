// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get myLocation => 'My location';

  @override
  String get looking => 'Looking at the sky…';

  @override
  String get showCities => 'Shows all cities';

  @override
  String get tryAgain => 'Try again';

  @override
  String get openSettings => 'Open settings';

  @override
  String get chooseCity => 'Choose a city';

  @override
  String get pullToRefresh => 'Pull to refresh';

  @override
  String get releaseToRefresh => 'Release to refresh';

  @override
  String get updating => 'Updating…';

  @override
  String get updatedNow => 'Updated just now';

  @override
  String get updateFailed => 'Could not update';

  @override
  String updatedAt(String time) {
    return 'Updated at $time';
  }

  @override
  String updatedYesterdayAt(String time) {
    return 'Updated yesterday at $time';
  }

  @override
  String get showForecast => 'Show the forecast';

  @override
  String get next24Hours => 'Next 24 hours';

  @override
  String get nextDays => 'Next days';

  @override
  String get today => 'Today';

  @override
  String get highLow => 'High / low';

  @override
  String get feelsLike => 'Feels like';

  @override
  String get wind => 'Wind';

  @override
  String get humidity => 'Humidity';

  @override
  String get precipitation => 'Precipitation';

  @override
  String get uvIndex => 'UV index';

  @override
  String get sunrise => 'Sunrise';

  @override
  String get sunset => 'Sunset';

  @override
  String get daylight => 'Daylight';

  @override
  String backTo(String city) {
    return 'Back to $city';
  }

  @override
  String highAndLow(String high, String low) {
    return 'High $high, low $low';
  }

  @override
  String get now => 'Now';

  @override
  String get hour => 'Hour';

  @override
  String chanceOfRain(int percent) {
    return '$percent% rain';
  }

  @override
  String get loading => 'Loading';

  @override
  String get cities => 'Cities';

  @override
  String get done => 'Done';

  @override
  String get searchCity => 'Search for a city';

  @override
  String get searchFailed => 'The search failed. Are you online?';

  @override
  String get noCityFound => 'No city found.';

  @override
  String removed(String city) {
    return '$city removed';
  }

  @override
  String get undo => 'Undo';

  @override
  String remove(String city) {
    return 'Remove $city';
  }

  @override
  String get notAvailable => 'Not available';

  @override
  String get settings => 'Settings';

  @override
  String get weatherCredit => 'Weather data by Open-Meteo.com';

  @override
  String get otherCredits =>
      'Official warnings from Deutscher Wetterdienst through Bright Sky, only for Germany. Air quality and pollen from Copernicus (CAMS). City search with GeoNames.';

  @override
  String gusts(String speed) {
    return 'Gusts $speed';
  }

  @override
  String warningLevel(int level) {
    return 'Level $level of 4';
  }

  @override
  String warningFrom(String time) {
    return 'From $time';
  }

  @override
  String get warningSource => 'Source: Deutscher Wetterdienst';

  @override
  String get licences => 'Licences';

  @override
  String get locationOff => 'Location services are disabled.';

  @override
  String get locationDenied => 'The app may not use your location.';

  @override
  String get locationBlocked =>
      'The app may not use your location. You can allow it in the system settings.';

  @override
  String get noPosition => 'Your location could not be determined.';

  @override
  String get serviceDown => 'The weather service is not available right now.';

  @override
  String get offline => 'The weather could not be loaded. Are you online?';

  @override
  String get language => 'Language';

  @override
  String get temperature => 'Temperature';

  @override
  String get newMoon => 'New moon';

  @override
  String get waxingCrescent => 'Waxing crescent';

  @override
  String get firstQuarter => 'First quarter';

  @override
  String get waxingGibbous => 'Waxing moon';

  @override
  String get fullMoon => 'Full moon';

  @override
  String get waningGibbous => 'Waning moon';

  @override
  String get lastQuarter => 'Last quarter';

  @override
  String get waningCrescent => 'Waning crescent';

  @override
  String get sunNeverRises => 'The sun doesn\'t rise.';

  @override
  String get sunNeverSets => 'The sun doesn\'t set.';

  @override
  String get widget => 'Home screen widget';

  @override
  String get add => 'Add';

  @override
  String get added => 'Added';

  @override
  String get morningMessage => 'Morning message';

  @override
  String get on => 'On';

  @override
  String get off => 'Off';

  @override
  String get followLocation => 'Follow my location';

  @override
  String get followLocationHint =>
      'The widget and the morning message show the last place where you opened the app. To follow you, they need your location all the time, even when the app is closed. It is only used to load the weather, and only stored roughly and on this phone.';

  @override
  String get tapToUpdate => 'Tap to update';
}
