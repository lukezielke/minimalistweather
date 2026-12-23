import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/weather.dart';
import '../models/weather_story.dart';
import '../theme/sky_palette.dart';
import '../widgets/chevron.dart';
import '../widgets/fact_grid.dart';
import '../widgets/format.dart';
import '../widgets/hourly_chart.dart';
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

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.hours, required this.city});

  final DailyWeather day;
  final List<HourlyWeather> hours;
  final String city;

  @override
  Widget build(BuildContext context) {
    final palette = SkyPalette.of(kindOfDay(hours));
    final texts = palette.theme.textTheme;
    return SkyPage(
      palette: palette,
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
                child: Text(
                  DateFormat.EEEE().format(day.date),
                  style: texts.headlineSmall,
                ),
              ),
              const SizedBox(height: 20),
              _HighAndLow(day),
              const SizedBox(height: 22),
              Text(describeDay(day, hours), style: texts.headlineMedium),
              const SizedBox(height: 28),
              HourlyChart(hours: hours, initialIndex: 12),
              const SizedBox(height: 28),
              FactGrid([
                ('Feels like', formatDegrees(day.feelsLikeMax)),
                ('Wind', '${day.windSpeedMax.round()} km/h'),
                ('Precipitation', formatMillimetres(day.precipitationSum)),
                ('Humidity', '${day.humidityMean}%'),
                ('UV index', '${day.uvIndexMax?.round() ?? '–'}'),
                (
                  'Daylight',
                  '${formatTime(day.sunrise)} – ${formatTime(day.sunset)}',
                ),
              ]),
            ],
          ),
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
      label: 'Back to $city',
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
    final high = formatDegrees(day.temperatureMax);
    final low = formatDegrees(day.temperatureMin);
    return Semantics(
      label: 'High $high, low $low',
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
