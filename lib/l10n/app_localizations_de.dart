// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get myLocation => 'Mein Standort';

  @override
  String get looking => 'Ein Blick zum Himmel …';

  @override
  String get showCities => 'Zeigt alle Städte';

  @override
  String get tryAgain => 'Nochmal versuchen';

  @override
  String get openSettings => 'Einstellungen öffnen';

  @override
  String get chooseCity => 'Stadt auswählen';

  @override
  String get pullToRefresh => 'Zum Aktualisieren ziehen';

  @override
  String get releaseToRefresh => 'Zum Aktualisieren loslassen';

  @override
  String get updating => 'Wird aktualisiert …';

  @override
  String get updatedNow => 'Gerade aktualisiert';

  @override
  String get updateFailed => 'Aktualisieren nicht möglich';

  @override
  String updatedAt(String time) {
    return 'Stand: $time';
  }

  @override
  String updatedYesterdayAt(String time) {
    return 'Stand: gestern, $time';
  }

  @override
  String get showForecast => 'Vorhersage zeigen';

  @override
  String get next24Hours => 'Nächste 24 Stunden';

  @override
  String get nextDays => 'Nächste Tage';

  @override
  String get today => 'Heute';

  @override
  String get highLow => 'Max. / Min.';

  @override
  String get feelsLike => 'Gefühlt';

  @override
  String get wind => 'Wind';

  @override
  String get humidity => 'Luftfeuchte';

  @override
  String get precipitation => 'Niederschlag';

  @override
  String get uvIndex => 'UV-Index';

  @override
  String get sunrise => 'Sonnenaufgang';

  @override
  String get sunset => 'Sonnenuntergang';

  @override
  String get daylight => 'Tageslicht';

  @override
  String backTo(String city) {
    return 'Zurück zu $city';
  }

  @override
  String highAndLow(String high, String low) {
    return 'Höchstens $high, mindestens $low';
  }

  @override
  String get now => 'Jetzt';

  @override
  String get hour => 'Stunde';

  @override
  String chanceOfRain(int percent) {
    return '$percent % Regen';
  }

  @override
  String get loading => 'Wird geladen';

  @override
  String get cities => 'Städte';

  @override
  String get done => 'Fertig';

  @override
  String get searchCity => 'Stadt suchen';

  @override
  String get searchFailed => 'Die Suche hat nicht geklappt. Bist du online?';

  @override
  String get noCityFound => 'Keine Stadt gefunden.';

  @override
  String removed(String city) {
    return '$city entfernt';
  }

  @override
  String get undo => 'Rückgängig';

  @override
  String remove(String city) {
    return '$city entfernen';
  }

  @override
  String get notAvailable => 'Nicht verfügbar';

  @override
  String get settings => 'Einstellungen';

  @override
  String get weatherCredit => 'Wetterdaten von Open-Meteo.com';

  @override
  String get otherCredits =>
      'Amtliche Warnungen vom Deutschen Wetterdienst über Bright Sky, nur für Deutschland. Luftqualität und Pollen von Copernicus (CAMS). Städtesuche mit GeoNames.';

  @override
  String gusts(String speed) {
    return 'Böen $speed';
  }

  @override
  String warningLevel(int level) {
    return 'Stufe $level von 4';
  }

  @override
  String warningFrom(String time) {
    return 'Ab $time';
  }

  @override
  String get warningSource => 'Quelle: Deutscher Wetterdienst';

  @override
  String get licences => 'Lizenzen';

  @override
  String get locationOff => 'Der Standort ist ausgeschaltet.';

  @override
  String get locationDenied => 'Die App darf deinen Standort nicht verwenden.';

  @override
  String get locationBlocked =>
      'Die App darf deinen Standort nicht verwenden. Du kannst es in den Einstellungen erlauben.';

  @override
  String get noPosition => 'Dein Standort konnte nicht bestimmt werden.';

  @override
  String get serviceDown => 'Der Wetterdienst ist gerade nicht verfügbar.';

  @override
  String get offline =>
      'Das Wetter konnte nicht geladen werden. Bist du online?';

  @override
  String get language => 'Sprache';

  @override
  String get temperature => 'Temperatur';

  @override
  String get newMoon => 'Neumond';

  @override
  String get waxingCrescent => 'Zunehmende Sichel';

  @override
  String get firstQuarter => 'Erstes Viertel';

  @override
  String get waxingGibbous => 'Zunehmender Mond';

  @override
  String get fullMoon => 'Vollmond';

  @override
  String get waningGibbous => 'Abnehmender Mond';

  @override
  String get lastQuarter => 'Letztes Viertel';

  @override
  String get waningCrescent => 'Abnehmende Sichel';

  @override
  String get sunNeverRises => 'Die Sonne geht nicht auf.';

  @override
  String get sunNeverSets => 'Die Sonne geht nicht unter.';

  @override
  String get widget => 'Widget für den Startbildschirm';

  @override
  String get add => 'Hinzufügen';

  @override
  String get added => 'Hinzugefügt';

  @override
  String get morningMessage => 'Nachricht am Morgen';

  @override
  String get on => 'An';

  @override
  String get off => 'Aus';

  @override
  String get followLocation => 'Meinem Standort folgen';

  @override
  String get followLocationHint =>
      'Widget und Nachricht zeigen den Ort, an dem du die App zuletzt geöffnet hast. Um dir zu folgen, brauchen sie deinen Standort immer, auch wenn die App geschlossen ist. Er wird nur genutzt, um das Wetter zu laden, und nur ungefähr und auf diesem Handy gespeichert.';

  @override
  String get tapToUpdate => 'Zum Aktualisieren tippen';
}
