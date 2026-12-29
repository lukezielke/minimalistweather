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
    this.onDayShown,
  });

  final Weather weather;
  final List<DailyWeather> days;
  final int initialIndex;
  final String city;

  /// Called with the index of the day after swiping to it.
  final ValueChanged<int>? onDayShown;

  @override
  State<DayPage> createState() => _DayPageState();
}

class _DayPageState extends State<DayPage> {
  late final _controller = PageController(initialPage: widget.initialIndex);

  /// The hours that are picked on the timelines, by the index of the day. They
  /// decide the colour of the page.
  final _picked = <int, int>{};

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  SkyPalette _paletteOf(int index) {
    final hours = widget.weather.hoursOf(widget.days[index]);
    final picked = _picked[index];
    return picked == null
        ? SkyPalette.of(kindOfDay(hours))
        : SkyPalette.ofHour(hours[picked]);
  }

  /// Forgets what was picked on the pages that are no longer visible.
  void _onSettled(int index) {
    if (_picked.keys.any((key) => key != index)) {
      setState(() => _picked.removeWhere((key, _) => key != index));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SkyPageView(
      controller: _controller,
      pages: [for (var i = 0; i < widget.days.length; i++) (i, _paletteOf(i))],
      onPageChanged: widget.onDayShown,
      onSettled: _onSettled,
      itemBuilder: (context, index) => _Day(
        day: widget.days[index],
        hours: widget.weather.hoursOf(widget.days[index]),
        city: widget.city,
        picked: _picked[index],
        onPicked: (hour) => setState(() => _picked[index] = hour),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.day,
    required this.hours,
    required this.city,
    required this.picked,
    required this.onPicked,
  });

  final DailyWeather day;
  final List<HourlyWeather> hours;
  final String city;

  /// The index of the picked hour, if any.
  final int? picked;
  final ValueChanged<int> onPicked;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final formats = Formats.of(context);
    final styles = Theme.of(context).textTheme;
    return SafeArea(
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
              child: Text(
                formats.weekday(day.date),
                style: styles.headlineSmall,
              ),
            ),
            const SizedBox(height: 20),
            _HighAndLow(day),
            const SizedBox(height: 22),
            Text(
              formats.writer.tell(storyOfDay(day, hours)),
              style: styles.headlineMedium,
            ),
            const SizedBox(height: 28),
            HourlyChart(
              hours: hours,
              selected: picked ?? math.min(12, hours.length - 1),
              onSelected: onPicked,
            ),
            const SizedBox(height: 28),
            FactGrid([
              Fact(texts.feelsLike, formats.degrees(day.feelsLikeMax)),
              windFact(
                texts,
                formats,
                day.windSpeedMax,
                direction: day.windDirection,
                gusts: day.windGustsMax,
              ),
              Fact(texts.precipitation, formats.rain(day.precipitationSum)),
              Fact(texts.humidity, formats.percent(day.humidityMean)),
              Fact(texts.uvIndex, '${day.uvIndexMax?.round() ?? '–'}'),
              Fact(texts.daylight, formats.duration(day.daylight)),
            ]),
            const SizedBox(height: 28),
            SkyArc(SunPath.ofDay(day)),
          ],
        ),
      ),
    );
  }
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
