import '../l10n/app_localizations.dart';
import '../models/settings.dart';
import '../models/weather_story.dart';
import '../services/saved_reports.dart';
import '../theme/sky_palette.dart';
import 'formats.dart';

/// How long the widget shows a forecast.
const _maxWidgetAge = Duration(hours: 24);

/// How old the forecast may be when the morning message comes.
const _maxMessageAge = Duration(hours: 12);

/// Everything the widget shows until the forecast is too old: one entry for
/// each hour, so that it stays right without an update.
Map<String, dynamic> widgetContentOf(SavedReport report, Settings settings) {
  final (:city, :weather, :loadedAt) = report;
  final texts = lookupAppLocalizations(settings.language.locale);
  final formats = _formatsOf(settings);
  final expires = loadedAt.add(_maxWidgetAge);
  final current = weather.next24Hours(loadedAt).first.time;
  return {
    'city': city.isEmpty ? texts.myLocation : city,
    'expires': expires.millisecondsSinceEpoch,
    'expired_text': texts.tapToUpdate,
    'hours': [
      for (final hour in weather.hourly)
        if (hour.time.subtract(weather.utcOffset) case final moment
            when !hour.time.isBefore(current) && moment.isBefore(expires))
          () {
            final palette = SkyPalette.ofNext(weather.next24Hours(moment));
            final story = _storyAt(report, moment);
            return {
              'from': moment.millisecondsSinceEpoch,
              'temperature': formats.degrees(hour.temperature),
              'text': formats.writer.tell(story),
              'short_text': formats.writer.outlook(story.outlook),
              'background': palette.background.toARGB32(),
              'color': palette.text.toARGB32(),
              'secondary_color': palette.secondaryText.toARGB32(),
            };
          }(),
    ],
  };
}

/// The next morning message, or null if there is none or the forecast will be
/// too old by then.
({DateTime at, String title, String body})? nextMessageOf(
  SavedReport report,
  Settings settings,
  DateTime now,
) {
  final minutes = settings.messageMinutes;
  if (minutes == null) return null;
  final local = now.toLocal();
  DateTime on(int day) =>
      DateTime(local.year, local.month, day, minutes ~/ 60, minutes % 60);
  final today = on(local.day);
  final at = today.isAfter(local) ? today : on(local.day + 1);
  if (at.difference(report.loadedAt) > _maxMessageAge) return null;

  final formats = _formatsOf(settings);
  final day = report.weather.dayAt(at);
  return (
    at: at,
    title: [
      if (report.city.isNotEmpty) report.city,
      '${formats.degrees(day.temperatureMax)} / '
          '${formats.degrees(day.temperatureMin)}',
    ].join(', '),
    body: formats.writer.tell(_storyAt(report, at)),
  );
}

/// Without "in about 20 minutes", as nobody knows when this is read.
Story _storyAt(SavedReport report, DateTime moment) => storyOfNext(
  report.weather,
  moment,
  loadedAt: moment.subtract(const Duration(hours: 1)),
);

Formats _formatsOf(Settings settings) => Formats(
  languageCode: settings.language.code,
  units: settings.units,
  uses24Hours: true,
);
