import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @myLocation.
  ///
  /// In en, this message translates to:
  /// **'My location'**
  String get myLocation;

  /// No description provided for @looking.
  ///
  /// In en, this message translates to:
  /// **'Looking at the sky…'**
  String get looking;

  /// No description provided for @showCities.
  ///
  /// In en, this message translates to:
  /// **'Shows all cities'**
  String get showCities;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @chooseCity.
  ///
  /// In en, this message translates to:
  /// **'Choose a city'**
  String get chooseCity;

  /// No description provided for @pullToRefresh.
  ///
  /// In en, this message translates to:
  /// **'Pull to refresh'**
  String get pullToRefresh;

  /// No description provided for @releaseToRefresh.
  ///
  /// In en, this message translates to:
  /// **'Release to refresh'**
  String get releaseToRefresh;

  /// No description provided for @updating.
  ///
  /// In en, this message translates to:
  /// **'Updating…'**
  String get updating;

  /// No description provided for @updatedNow.
  ///
  /// In en, this message translates to:
  /// **'Updated just now'**
  String get updatedNow;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update'**
  String get updateFailed;

  /// No description provided for @updatedAt.
  ///
  /// In en, this message translates to:
  /// **'Updated at {time}'**
  String updatedAt(String time);

  /// No description provided for @updatedYesterdayAt.
  ///
  /// In en, this message translates to:
  /// **'Updated yesterday at {time}'**
  String updatedYesterdayAt(String time);

  /// No description provided for @showForecast.
  ///
  /// In en, this message translates to:
  /// **'Show the forecast'**
  String get showForecast;

  /// No description provided for @next24Hours.
  ///
  /// In en, this message translates to:
  /// **'Next 24 hours'**
  String get next24Hours;

  /// No description provided for @nextDays.
  ///
  /// In en, this message translates to:
  /// **'Next days'**
  String get nextDays;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @highLow.
  ///
  /// In en, this message translates to:
  /// **'High / low'**
  String get highLow;

  /// No description provided for @feelsLike.
  ///
  /// In en, this message translates to:
  /// **'Feels like'**
  String get feelsLike;

  /// No description provided for @wind.
  ///
  /// In en, this message translates to:
  /// **'Wind'**
  String get wind;

  /// No description provided for @humidity.
  ///
  /// In en, this message translates to:
  /// **'Humidity'**
  String get humidity;

  /// No description provided for @precipitation.
  ///
  /// In en, this message translates to:
  /// **'Precipitation'**
  String get precipitation;

  /// No description provided for @uvIndex.
  ///
  /// In en, this message translates to:
  /// **'UV index'**
  String get uvIndex;

  /// No description provided for @sunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get sunrise;

  /// No description provided for @sunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get sunset;

  /// No description provided for @daylight.
  ///
  /// In en, this message translates to:
  /// **'Daylight'**
  String get daylight;

  /// No description provided for @backTo.
  ///
  /// In en, this message translates to:
  /// **'Back to {city}'**
  String backTo(String city);

  /// No description provided for @highAndLow.
  ///
  /// In en, this message translates to:
  /// **'High {high}, low {low}'**
  String highAndLow(String high, String low);

  /// No description provided for @now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get now;

  /// No description provided for @hour.
  ///
  /// In en, this message translates to:
  /// **'Hour'**
  String get hour;

  /// No description provided for @chanceOfRain.
  ///
  /// In en, this message translates to:
  /// **'{percent}% rain'**
  String chanceOfRain(int percent);

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @cities.
  ///
  /// In en, this message translates to:
  /// **'Cities'**
  String get cities;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @searchCity.
  ///
  /// In en, this message translates to:
  /// **'Search for a city'**
  String get searchCity;

  /// No description provided for @searchFailed.
  ///
  /// In en, this message translates to:
  /// **'The search failed. Are you online?'**
  String get searchFailed;

  /// No description provided for @noCityFound.
  ///
  /// In en, this message translates to:
  /// **'No city found.'**
  String get noCityFound;

  /// No description provided for @removed.
  ///
  /// In en, this message translates to:
  /// **'{city} removed'**
  String removed(String city);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove {city}'**
  String remove(String city);

  /// No description provided for @notAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get notAvailable;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @weatherCredit.
  ///
  /// In en, this message translates to:
  /// **'Weather data by Open-Meteo.com'**
  String get weatherCredit;

  /// No description provided for @otherCredits.
  ///
  /// In en, this message translates to:
  /// **'Official warnings from Deutscher Wetterdienst through Bright Sky, only for Germany. Air quality and pollen from Copernicus (CAMS). City search with GeoNames.'**
  String get otherCredits;

  /// No description provided for @gusts.
  ///
  /// In en, this message translates to:
  /// **'Gusts {speed}'**
  String gusts(String speed);

  /// No description provided for @warningLevel.
  ///
  /// In en, this message translates to:
  /// **'Level {level} of 4'**
  String warningLevel(int level);

  /// No description provided for @warningFrom.
  ///
  /// In en, this message translates to:
  /// **'From {time}'**
  String warningFrom(String time);

  /// No description provided for @warningSource.
  ///
  /// In en, this message translates to:
  /// **'Source: Deutscher Wetterdienst'**
  String get warningSource;

  /// No description provided for @licences.
  ///
  /// In en, this message translates to:
  /// **'Licences'**
  String get licences;

  /// No description provided for @locationOff.
  ///
  /// In en, this message translates to:
  /// **'Location services are disabled.'**
  String get locationOff;

  /// No description provided for @locationDenied.
  ///
  /// In en, this message translates to:
  /// **'The app may not use your location.'**
  String get locationDenied;

  /// No description provided for @locationBlocked.
  ///
  /// In en, this message translates to:
  /// **'The app may not use your location. You can allow it in the system settings.'**
  String get locationBlocked;

  /// No description provided for @noPosition.
  ///
  /// In en, this message translates to:
  /// **'Your location could not be determined.'**
  String get noPosition;

  /// No description provided for @serviceDown.
  ///
  /// In en, this message translates to:
  /// **'The weather service is not available right now.'**
  String get serviceDown;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'The weather could not be loaded. Are you online?'**
  String get offline;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @temperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get temperature;

  /// No description provided for @newMoon.
  ///
  /// In en, this message translates to:
  /// **'New moon'**
  String get newMoon;

  /// No description provided for @waxingCrescent.
  ///
  /// In en, this message translates to:
  /// **'Waxing crescent'**
  String get waxingCrescent;

  /// No description provided for @firstQuarter.
  ///
  /// In en, this message translates to:
  /// **'First quarter'**
  String get firstQuarter;

  /// No description provided for @waxingGibbous.
  ///
  /// In en, this message translates to:
  /// **'Waxing moon'**
  String get waxingGibbous;

  /// No description provided for @fullMoon.
  ///
  /// In en, this message translates to:
  /// **'Full moon'**
  String get fullMoon;

  /// No description provided for @waningGibbous.
  ///
  /// In en, this message translates to:
  /// **'Waning moon'**
  String get waningGibbous;

  /// No description provided for @lastQuarter.
  ///
  /// In en, this message translates to:
  /// **'Last quarter'**
  String get lastQuarter;

  /// No description provided for @waningCrescent.
  ///
  /// In en, this message translates to:
  /// **'Waning crescent'**
  String get waningCrescent;

  /// No description provided for @sunNeverRises.
  ///
  /// In en, this message translates to:
  /// **'The sun doesn\'t rise.'**
  String get sunNeverRises;

  /// No description provided for @sunNeverSets.
  ///
  /// In en, this message translates to:
  /// **'The sun doesn\'t set.'**
  String get sunNeverSets;

  /// No description provided for @widget.
  ///
  /// In en, this message translates to:
  /// **'Home screen widget'**
  String get widget;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @added.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get added;

  /// No description provided for @morningMessage.
  ///
  /// In en, this message translates to:
  /// **'Morning message'**
  String get morningMessage;

  /// No description provided for @on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get on;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @followLocation.
  ///
  /// In en, this message translates to:
  /// **'Follow my location'**
  String get followLocation;

  /// No description provided for @followLocationHint.
  ///
  /// In en, this message translates to:
  /// **'The widget and the morning message show the last place where you opened the app. To follow you, they need your location all the time, even when the app is closed. It is only used to load the weather, and only stored roughly and on this phone.'**
  String get followLocationHint;

  /// No description provided for @tapToUpdate.
  ///
  /// In en, this message translates to:
  /// **'Tap to update'**
  String get tapToUpdate;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
