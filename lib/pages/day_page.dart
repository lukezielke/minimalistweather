import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/sun_path.dart';
import '../models/weather.dart';
import '../models/weather_story.dart';
import '../l10n/app_localizations.dart';
import '../text/formats.dart';
import '../theme/sky_palette.dart';
import '../widgets/chevron.dart';
import '../widgets/fact_grid.dart';
import '../widgets/hourly_chart.dart';
import '../widgets/sky_arc.dart';
import '../widgets/sky_page.dart';

/// The upcoming [days] in detail, side by side.
class DayPage extends StatefulWidget {
  const DayPage({
    super.key,
    required this.weather,
    required this.days,
    required this.initialIndex,
    required this.city,
  });

  final Weather weather;
  final List<DailyWeather> days;
  final int initialIndex;
  final String city;

  @override
  State<DayPage> createState() => _DayPageState();
}

class _DayPageState extends State<DayPage> {
  late final _controller = PageController(initialPage: widget.initialIndex);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      controller: _controller,
      itemCount: widget.days.length,
      itemBuilder: (context, index) => _Day(
        day: widget.days[index],
        hours: widget.weather.hoursOf(widget.days[index]),
        city: widget.city,
      ),
    );
  }
}

class _Day extends StatefulWidget {
  const _Day({required this.day, required this.hours, required this.city});

  final DailyWeather day;
  final List<HourlyWeather> hours;
  final String city;

  @override
  State<_Day> createState() => _DayState();
}

class _DayState extends State<_Day> {
  /// Null until an hour is picked, which then decides the colour of the page.
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final _Day(:day, :hours, :city) = widget;
    final picked = _picked;
    final texts = AppLocalizations.of(context);
    final formats = Formats.of(context);
    return SkyPage(
      palette: picked == null
          ? SkyPalette.of(kindOfDay(hours))
          : SkyPalette.ofHour(hours[picked]),
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            28,
            24,
            28,
            40 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BackButton(city),
              const SizedBox(height: 14),
              Semantics(
                header: true,
                child: _Text(
                  formats.weekday(day.date),
                  style: (texts) => texts.headlineSmall,
                ),
              ),
              const SizedBox(height: 20),
              _HighAndLow(day),
              const SizedBox(height: 22),
              _Text(
                formats.writer.tell(storyOfDay(day, hours)),
                style: (texts) => texts.headlineMedium,
              ),
              const SizedBox(height: 28),
              HourlyChart(
                hours: hours,
                selected: picked ?? math.min(12, hours.length - 1),
                onSelected: (index) => setState(() => _picked = index),
              ),
              const SizedBox(height: 28),
              FactGrid([
                (texts.feelsLike, formats.degrees(day.feelsLikeMax)),
                (texts.wind, formats.speed(day.windSpeedMax)),
                (texts.precipitation, formats.rain(day.precipitationSum)),
                (texts.humidity, formats.percent(day.humidityMean)),
                (texts.uvIndex, '${day.uvIndexMax?.round() ?? '–'}'),
                (texts.daylight, formats.duration(day.daylight)),
              ]),
              const SizedBox(height: 28),
              SkyArc(SunPath.ofDay(day)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Text in the colours of the page around it.
class _Text extends StatelessWidget {
  const _Text(this.text, {required this.style});

  final String text;
  final TextStyle? Function(TextTheme texts) style;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: style(Theme.of(context).textTheme));
}

class _BackButton extends StatelessWidget {
  const _BackButton(this.city);

  final String city;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).backTo(city),
      excludeSemantics: true,
      onTap: () => Navigator.of(context).pop(),
      child: InkWell(
        onTap: () => Navigator.of(context).pop(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Chevron(AxisDirection.left, color: color),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  city,
                  style: theme.textTheme.bodyLarge!.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HighAndLow extends StatelessWidget {
  const _HighAndLow(this.day);

  final DailyWeather day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formats = Formats.of(context);
    final high = formats.degrees(day.temperatureMax);
    final low = formats.degrees(day.temperatureMin);
    return Semantics(
      label: AppLocalizations.of(context).highAndLow(high, low),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            // Lines up the digits, not the space around them.
            Transform.translate(
              offset: const Offset(-4, 0),
              child: Text(
                high,
                textScaler: TextScaler.noScaling,
                style: theme.textTheme.displayMedium,
              ),
            ),
            const SizedBox(width: 16),
            Text(
              low,
              textScaler: TextScaler.noScaling,
              style: theme.textTheme.displaySmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
