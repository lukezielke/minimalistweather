import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/weather.dart';
import '../models/weather_report.dart';
import '../models/weather_story.dart';
import '../state/place_weather.dart';
import '../theme/sky_palette.dart';
import '../widgets/chevron.dart';
import '../widgets/fact_grid.dart';
import '../widgets/format.dart';
import '../widgets/hourly_chart.dart';
import '../widgets/loading_dots.dart';
import '../widgets/sky_page.dart';
import 'day_page.dart';

/// The weather at one place: now, and further down the days ahead.
class PlacePage extends StatelessWidget {
  const PlacePage({
    super.key,
    required this.weather,
    required this.index,
    required this.count,
    required this.onOpenCities,
  });

  final PlaceWeather weather;

  /// The position among all [count] places.
  final int index;
  final int count;
  final VoidCallback onOpenCities;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: weather,
      builder: (context, _) {
        final header = _Header(
          city: weather.city ?? 'My location',
          index: index,
          count: count,
          onOpenCities: onOpenCities,
        );
        if (weather.report case final report?) {
          return _Report(
            report: report,
            city: weather.city ?? 'My location',
            header: header,
            onRefresh: weather.load,
          );
        }
        return SkyPage(
          palette: SkyPalette.neutral,
          child: SafeArea(
            child: Padding(
              padding: _pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  header,
                  Expanded(
                    child: switch (weather.errorMessage) {
                      final message? => Align(
                        alignment: Alignment.centerLeft,
                        child: _ErrorMessage(message, onRetry: weather.load),
                      ),
                      null => const Center(child: LoadingDots()),
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

const _pagePadding = EdgeInsets.fromLTRB(28, 24, 28, 0);

/// The name of the city, which opens the list of cities, and a dot per place.
class _Header extends StatelessWidget {
  const _Header({
    required this.city,
    required this.index,
    required this.count,
    required this.onOpenCities,
  });

  final String city;
  final int index;
  final int count;
  final VoidCallback onOpenCities;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          hint: 'Shows all cities',
          child: InkWell(
            onTap: onOpenCities,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: 1,
                heightFactor: 1,
                child: Text(city, style: theme.textTheme.titleMedium),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 5,
          child: count < 2
              ? null
              : Row(
                  spacing: 6,
                  children: [
                    for (var i = 0; i < count; i++)
                      Container(
                        width: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: i == index ? 1 : 0.3,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage(this.message, {required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 48),
              side: BorderSide(color: theme.colorScheme.onSurface),
              textStyle: theme.textTheme.bodyLarge,
            ),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _Report extends StatefulWidget {
  const _Report({
    required this.report,
    required this.city,
    required this.header,
    required this.onRefresh,
  });

  final WeatherReport report;
  final String city;
  final Widget header;
  final Future<bool> Function() onRefresh;

  @override
  State<_Report> createState() => _ReportState();
}

class _ReportState extends State<_Report> {
  final _scrollController = ScrollController();
  final _isAtTop = ValueNotifier(true);
  final _refreshText = ValueNotifier('');
  Timer? _hideRefreshText;

  /// Null until an hour is picked, which then decides the colour of the page.
  DateTime? _pickedTime;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    _isAtTop.value = _scrollController.offset < 40;
    // The first screen is about now, so its colour should be too.
    if (_isAtTop.value && _pickedTime != null) {
      setState(() => _pickedTime = null);
    }
  }

  @override
  void dispose() {
    _hideRefreshText?.cancel();
    _scrollController.dispose();
    _isAtTop.dispose();
    _refreshText.dispose();
    super.dispose();
  }

  void _scrollDown() {
    final position = _scrollController.position;
    final target = (position.viewportDimension * 0.92).clamp(
      0.0,
      position.maxScrollExtent,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      _scrollController.jumpTo(target);
    } else {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _onRefreshStatus(RefreshIndicatorStatus? status) {
    final text = switch (status) {
      RefreshIndicatorStatus.drag => 'Pull to refresh',
      RefreshIndicatorStatus.armed => 'Release to refresh',
      RefreshIndicatorStatus.snap ||
      RefreshIndicatorStatus.refresh => 'Updating…',
      RefreshIndicatorStatus.canceled => '',
      // [_refresh] shows the result.
      RefreshIndicatorStatus.done || null => null,
    };
    if (text != null) _refreshText.value = text;
  }

  Future<void> _refresh() async {
    final succeeded = await widget.onRefresh();
    if (!mounted) return;
    _refreshText.value = succeeded ? 'Updated just now' : 'Could not update';
    _hideRefreshText?.cancel();
    _hideRefreshText = Timer(
      const Duration(seconds: 2),
      () => _refreshText.value = '',
    );
  }

  void _openDay(List<DailyWeather> days, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DayPage(
          weather: widget.report.weather,
          days: days,
          initialIndex: index,
          city: widget.city,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final weather = widget.report.weather;
    final now = clock.now();
    final hours = weather.next24Hours(now);
    final today = weather.dayAt(now);
    final days = weather.daysAfter(now);
    // Not found if nothing was picked, or if that hour has passed.
    final picked = hours.indexWhere((hour) => hour.time == _pickedTime);
    return SkyPage(
      palette: picked < 0
          ? SkyPalette.of(kindOfNext(hours), isDay: hours.first.isDay)
          : SkyPalette.ofHour(hours[picked]),
      child: Stack(
        children: [
          Positioned(
            top: MediaQuery.paddingOf(context).top + 4,
            left: 0,
            right: 0,
            child: _RefreshText(_refreshText),
          ),
          RefreshIndicator.noSpinner(
            onRefresh: _refresh,
            onStatusChange: _onRefreshStatus,
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: _Now(
                        header: widget.header,
                        temperature: hours.first.temperature,
                        story: describeNext(hours, today),
                        isAtTop: _isAtTop,
                        onScrollDown: _scrollDown,
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: _Ahead(
                        weather: weather,
                        hours: hours,
                        today: today,
                        days: days,
                        selectedHour: math.max(0, picked),
                        onHourSelected: (index) =>
                            setState(() => _pickedTime = hours[index].time),
                        onOpenDay: (index) => _openDay(days, index),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RefreshText extends StatelessWidget {
  const _RefreshText(this.text);

  final ValueNotifier<String> text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder(
      valueListenable: text,
      builder: (_, text, _) => Semantics(
        liveRegion: true,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Fills the first screen: only the city, the temperature and a short text.
class _Now extends StatelessWidget {
  const _Now({
    required this.header,
    required this.temperature,
    required this.story,
    required this.isAtTop,
    required this.onScrollDown,
  });

  final Widget header;
  final double temperature;
  final String story;
  final ValueNotifier<bool> isAtTop;
  final VoidCallback onScrollDown;

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    return SafeArea(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: _pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                SizedBox(height: MediaQuery.sizeOf(context).height * 0.08),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  // Lines up the digits, not the space around them.
                  child: Transform.translate(
                    offset: const Offset(-8, 0),
                    child: Text(
                      formatDegrees(temperature),
                      // Already huge, so it doesn't need to grow further.
                      textScaler: TextScaler.noScaling,
                      style: texts.displayLarge,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text(story, style: texts.headlineLarge),
              ],
            ),
          ),
          ValueListenableBuilder(
            valueListenable: isAtTop,
            builder: (_, isAtTop, child) => AnimatedOpacity(
              opacity: isAtTop ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: child,
            ),
            child: Center(
              child: IconButton(
                onPressed: onScrollDown,
                tooltip: 'Show the forecast',
                constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
                icon: const Chevron(AxisDirection.down),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Everything below the first screen.
class _Ahead extends StatelessWidget {
  const _Ahead({
    required this.weather,
    required this.hours,
    required this.today,
    required this.days,
    required this.selectedHour,
    required this.onHourSelected,
    required this.onOpenDay,
  });

  final Weather weather;
  final List<HourlyWeather> hours;
  final DailyWeather today;
  final List<DailyWeather> days;
  final int selectedHour;
  final ValueChanged<int> onHourSelected;
  final ValueChanged<int> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final now = hours.first;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 56),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Title('Next 24 hours'),
          HourlyChart(
            hours: hours,
            startsNow: true,
            selected: selectedHour,
            onSelected: onHourSelected,
          ),
          const SizedBox(height: 48),
          const _Title('Next days'),
          for (final (index, day) in days.indexed)
            _DayRow(
              day,
              summary: summarizeDay(day, weather.hoursOf(day)),
              onTap: () => onOpenDay(index),
            ),
          const SizedBox(height: 44),
          const _Title('Today'),
          FactGrid([
            (
              'High / low',
              '${formatDegrees(today.temperatureMax)} / '
                  '${formatDegrees(today.temperatureMin)}',
            ),
            ('Feels like', formatDegrees(now.feelsLike)),
            ('Wind', '${now.windSpeed.round()} km/h'),
            ('Humidity', '${now.humidity}%'),
            ('Precipitation', formatMillimetres(today.precipitationSum)),
            ('UV index', '${today.uvIndexMax?.round() ?? '–'}'),
            ('Sunrise', formatTime(today.sunrise)),
            ('Sunset', formatTime(today.sunset)),
          ]),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        header: true,
        child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow(this.day, {required this.summary, required this.onTap});

  final DailyWeather day;
  final String summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.colorScheme.onSurfaceVariant;
    final amount = day.precipitationSum;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat.EEEE().format(day.date),
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        [
                          summary,
                          if (amount >= 0.05) formatMillimetres(amount),
                        ].join(', '),
                        style: theme.textTheme.bodyMedium!.copyWith(
                          color: secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Leaves room for the name of the day if the text is large.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * 0.35,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        Text(
                          formatDegrees(day.temperatureMax),
                          style: theme.textTheme.titleLarge,
                        ),
                        Container(
                          constraints: const BoxConstraints(minWidth: 48),
                          alignment: Alignment.centerRight,
                          child: Text(
                            formatDegrees(day.temperatureMin),
                            style: theme.textTheme.titleLarge!.copyWith(
                              color: secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                const Chevron(AxisDirection.right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
