import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../models/moon.dart';
import '../models/sun_path.dart';
import '../models/weather.dart';
import '../models/weather_exception.dart';
import '../models/weather_report.dart';
import '../models/weather_story.dart';
import '../models/weather_warning.dart';
import '../state/place_weather.dart';
import '../l10n/app_localizations.dart';
import '../text/formats.dart';
import '../theme/sky_palette.dart';
import '../widgets/chevron.dart';
import '../widgets/fact_grid.dart';
import '../widgets/growing_route.dart';
import '../widgets/hourly_chart.dart';
import '../widgets/reveal.dart';
import '../widgets/sky_arc.dart';
import 'day_page.dart';
import 'warnings_page.dart';

/// The weather at one place: now, and further down the days ahead.
class PlacePage extends StatefulWidget {
  const PlacePage({
    super.key,
    required this.weather,
    required this.index,
    required this.count,
    this.isLaunching = false,
    required this.pickedTime,
    required this.onTimePicked,
    required this.onOpenCities,
  });

  final PlaceWeather weather;

  /// The position among all [count] places.
  final int index;
  final int count;

  /// Whether this is the first thing the app shows.
  final bool isLaunching;

  /// The hour that is picked on the timeline, or null for now.
  final DateTime? pickedTime;
  final ValueChanged<DateTime?> onTimePicked;
  final VoidCallback onOpenCities;

  @override
  State<PlacePage> createState() => _PlacePageState();
}

class _PlacePageState extends State<PlacePage> {
  /// Whether the weather appears on an empty page, so that it should fade in.
  late bool _startsEmpty = widget.isLaunching;

  @override
  Widget build(BuildContext context) {
    final PlacePage(:weather, :index, :count, :onOpenCities) = widget;
    final city = weather.city ?? AppLocalizations.of(context).myLocation;
    final header = _Header(
      city: city,
      index: index,
      count: count,
      onOpenCities: onOpenCities,
    );
    if (weather.report case final report?) {
      final hours = report.weather.next24Hours(clock.now());
      // Not found if nothing was picked, or if that hour has passed.
      final picked = hours.indexWhere((hour) => hour.time == widget.pickedTime);
      return _Report(
        report: report,
        hours: hours,
        city: city,
        header: header,
        outdatedSince: weather.outdatedSince,
        fadesIn: _startsEmpty,
        selectedHour: math.max(0, picked),
        onHourPicked: widget.onTimePicked,
        onRefresh: weather.load,
      );
    }
    _startsEmpty = true;
    return SafeArea(
      child: Padding(
        padding: _pagePadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            header,
            Expanded(
              child: switch (weather.error) {
                final error? => Align(
                  alignment: Alignment.centerLeft,
                  child: _ErrorMessage(
                    error,
                    onRetry: weather.load,
                    onOpenSettings: weather.openSettings,
                    onOpenCities: onOpenCities,
                  ),
                ),
                null => const _Loading(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

const _pagePadding = EdgeInsets.fromLTRB(28, 24, 28, 0);

double _gapBelowHeader(BuildContext context) =>
    MediaQuery.sizeOf(context).height * 0.08;
const _gapBelowTemperature = 32.0;

/// An empty page. Only if loading takes a while, it says so where the weather
/// will be described.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    final temperature = texts.displayLarge!;
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        top:
            _gapBelowHeader(context) +
            temperature.fontSize! * temperature.height! +
            _gapBelowTemperature,
      ),
      child: Reveal(
        delay: const Duration(seconds: 1),
        child: Semantics(
          liveRegion: true,
          child: Text(
            AppLocalizations.of(context).looking,
            style: texts.headlineLarge,
          ),
        ),
      ),
    );
  }
}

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
          hint: AppLocalizations.of(context).showCities,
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

String _explain(Failure failure, AppLocalizations texts) => switch (failure) {
  Failure.locationOff => texts.locationOff,
  Failure.locationDenied => texts.locationDenied,
  Failure.locationBlocked => texts.locationBlocked,
  Failure.noPosition => texts.noPosition,
  Failure.serviceDown => texts.serviceDown,
  Failure.offline => texts.offline,
};

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage(
    this.error, {
    required this.onRetry,
    required this.onOpenSettings,
    required this.onOpenCities,
  });

  final WeatherException error;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenCities;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _explain(error.failure, texts),
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: error.failure.settings == null
                    ? onRetry
                    : onOpenSettings,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  side: BorderSide(color: theme.colorScheme.onSurface),
                  textStyle: theme.textTheme.bodyLarge,
                ),
                child: Text(
                  error.failure.settings == null
                      ? texts.tryAgain
                      : texts.openSettings,
                ),
              ),
              TextButton(
                onPressed: onOpenCities,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  textStyle: theme.textTheme.bodyLarge,
                ),
                child: Text(texts.chooseCity),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Report extends StatefulWidget {
  const _Report({
    required this.report,
    required this.hours,
    required this.city,
    required this.header,
    required this.outdatedSince,
    required this.fadesIn,
    required this.selectedHour,
    required this.onHourPicked,
    required this.onRefresh,
  });

  final WeatherReport report;

  /// The next 24 hours.
  final List<HourlyWeather> hours;
  final String city;
  final Widget header;

  /// Null unless the weather is old and can't be updated.
  final DateTime? outdatedSince;
  final bool fadesIn;
  final int selectedHour;

  /// Called with null to return to now.
  final ValueChanged<DateTime?> onHourPicked;
  final Future<bool> Function() onRefresh;

  @override
  State<_Report> createState() => _ReportState();
}

class _ReportState extends State<_Report> {
  final _scrollController = ScrollController();
  final _isAtTop = ValueNotifier(true);
  final _refreshText = ValueNotifier('');
  Timer? _hideRefreshText;

  /// The rows of the days ahead, to open their pages from there.
  final _rows = <DateTime, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    _isAtTop.value = _scrollController.offset < 40;
    // The first screen is about now, so its colour should be too.
    if (_isAtTop.value) widget.onHourPicked(null);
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
    final texts = AppLocalizations.of(context);
    final text = switch (status) {
      RefreshIndicatorStatus.drag => texts.pullToRefresh,
      RefreshIndicatorStatus.armed => texts.releaseToRefresh,
      RefreshIndicatorStatus.snap ||
      RefreshIndicatorStatus.refresh => texts.updating,
      RefreshIndicatorStatus.canceled => '',
      // [_refresh] shows the result.
      RefreshIndicatorStatus.done || null => null,
    };
    if (text != null) _refreshText.value = text;
  }

  Future<void> _refresh() async {
    final succeeded = await widget.onRefresh();
    if (!mounted) return;
    final texts = AppLocalizations.of(context);
    _refreshText.value = succeeded ? texts.updatedNow : texts.updateFailed;
    _hideRefreshText?.cancel();
    _hideRefreshText = Timer(
      const Duration(seconds: 2),
      () => _refreshText.value = '',
    );
  }

  void _openWarnings() {
    final weather = widget.report.weather;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => WarningsPage(
          palette: SkyPalette.ofNext(widget.hours),
          weather: weather,
          warnings: warningsFrom(weather.warnings ?? const [], clock.now()),
          city: widget.city,
        ),
      ),
    );
  }

  void _openDay(List<DailyWeather> days, int index) {
    final weather = widget.report.weather;
    var day = days[index];
    Widget buildPage(BuildContext context) => DayPage(
      weather: weather,
      days: days,
      initialIndex: index,
      city: widget.city,
      onDayShown: (index) {
        day = days[index];
        _scrollTo(_rows[day.date]);
      },
    );
    Navigator.of(context).push<void>(
      // On iOS, only the usual page can be swiped back.
      Theme.of(context).platform == TargetPlatform.iOS
          ? MaterialPageRoute(builder: buildPage)
          : GrowingRoute(
              builder: buildPage,
              originOf: () =>
                  _rows[day.date]?.currentContext?.findRenderObject()
                      as RenderBox?,
              colorOf: () =>
                  SkyPalette.of(kindOfDay(weather.hoursOf(day))).background,
              isStill: MediaQuery.disableAnimationsOf(context),
            ),
    );
  }

  /// Moves [row] onto the screen, so that its page can shrink back to it.
  void _scrollTo(GlobalKey? row) {
    final context = row?.currentContext;
    if (context == null) return;
    for (final policy in [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      Scrollable.ensureVisible(context, alignmentPolicy: policy);
    }
  }

  @override
  Widget build(BuildContext context) {
    final weather = widget.report.weather;
    final now = clock.now();
    final hours = widget.hours;
    final today = weather.dayAt(now);
    final days = weather.daysAfter(now);
    return Stack(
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
                      story: storyOfNext(
                        weather,
                        now,
                        loadedAt: widget.report.loadedAt,
                      ),
                      onOpenWarnings: _openWarnings,
                      outdatedSince: widget.outdatedSince,
                      fadesIn: widget.fadesIn,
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
                      now: now,
                      rowOf: (day) => _rows[day.date] ??= GlobalKey(),
                      selectedHour: widget.selectedHour,
                      onHourSelected: (index) =>
                          widget.onHourPicked(hours[index].time),
                      onOpenDay: (index) => _openDay(days, index),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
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
    required this.onOpenWarnings,
    required this.outdatedSince,
    required this.fadesIn,
    required this.isAtTop,
    required this.onScrollDown,
  });

  final Widget header;
  final double temperature;
  final Story story;
  final VoidCallback onOpenWarnings;
  final DateTime? outdatedSince;
  final bool fadesIn;
  final ValueNotifier<bool> isAtTop;
  final VoidCallback onScrollDown;

  @override
  Widget build(BuildContext context) {
    final formats = Formats.of(context);
    final texts = Theme.of(context).textTheme;
    final warning = switch (story.extra) {
      final OfficialWarning warning => warning,
      _ => null,
    };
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
                if (outdatedSince case final time?) _OutdatedText(time),
                SizedBox(height: _gapBelowHeader(context)),
                Reveal(
                  enabled: fadesIn,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        // Lines up the digits, not the space around them.
                        child: Transform.translate(
                          offset: const Offset(-8, 0),
                          child: _ChangingText(
                            formats.degrees(temperature),
                            // Already huge, so it doesn't need to grow further.
                            textScaler: TextScaler.noScaling,
                            style: texts.displayLarge,
                          ),
                        ),
                      ),
                      const SizedBox(height: _gapBelowTemperature),
                      _ChangingText(
                        warning == null
                            ? formats.writer.tell(story)
                            : formats.writer.outlook(story.outlook),
                        style: texts.headlineLarge,
                      ),
                      if (warning != null)
                        _WarningLink(
                          formats.writer.extra(warning),
                          onTap: onOpenWarnings,
                        ),
                    ],
                  ),
                ),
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
              child: Reveal(
                enabled: fadesIn,
                child: IconButton(
                  onPressed: onScrollDown,
                  tooltip: AppLocalizations.of(context).showForecast,
                  constraints: const BoxConstraints(
                    minWidth: 56,
                    minHeight: 56,
                  ),
                  icon: const Chevron(AxisDirection.down),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// An official warning, which opens the page with all of them.
class _WarningLink extends StatelessWidget {
  const _WarningLink(this.text, {required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Row(
          spacing: 14,
          children: [
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
            const Chevron(AxisDirection.right),
          ],
        ),
      ),
    ),
  );
}

/// Text that fades over when it changes.
class _ChangingText extends StatelessWidget {
  const _ChangingText(this.text, {required this.style, this.textScaler});

  final String text;
  final TextStyle? style;
  final TextScaler? textScaler;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 600),
    switchInCurve: Curves.easeInOut,
    switchOutCurve: Curves.easeInOut,
    layoutBuilder: (current, previous) =>
        Stack(alignment: Alignment.topLeft, children: [...previous, ?current]),
    child: Text(
      text,
      key: ValueKey(text),
      style: style,
      textScaler: textScaler,
    ),
  );
}

/// Tells that the weather is from an earlier [time] and can't be updated.
class _OutdatedText extends StatelessWidget {
  const _OutdatedText(this.time);

  final DateTime time;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Unlike the forecast, this is about the user's own clock.
    final local = time.toLocal();
    final texts = AppLocalizations.of(context);
    final at = Formats.of(context).time(local);
    final isToday = DateUtils.isSameDay(local, clock.now().toLocal());
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        isToday ? texts.updatedAt(at) : texts.updatedYesterdayAt(at),
        style: theme.textTheme.bodySmall!.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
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
    required this.now,
    required this.rowOf,
    required this.selectedHour,
    required this.onHourSelected,
    required this.onOpenDay,
  });

  final Weather weather;
  final List<HourlyWeather> hours;
  final DailyWeather today;
  final List<DailyWeather> days;
  final DateTime now;
  final Key Function(DailyWeather day) rowOf;
  final int selectedHour;
  final ValueChanged<int> onHourSelected;
  final ValueChanged<int> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final current = hours.first;
    final texts = AppLocalizations.of(context);
    final formats = Formats.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 56),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Title(texts.next24Hours),
          HourlyChart(
            hours: hours,
            startsNow: true,
            selected: selectedHour,
            onSelected: onHourSelected,
          ),
          const SizedBox(height: 48),
          _Title(texts.nextDays),
          for (final (index, day) in days.indexed)
            _DayRow(
              day,
              key: rowOf(day),
              summary: formats.writer.day(
                day.condition,
                kindOfDay(weather.hoursOf(day)),
              ),
              onTap: () => onOpenDay(index),
            ),
          const SizedBox(height: 44),
          _Title(texts.today),
          FactGrid([
            Fact(
              texts.highLow,
              '${formats.degrees(today.temperatureMax)} / '
              '${formats.degrees(today.temperatureMin)}',
            ),
            Fact(texts.feelsLike, formats.degrees(current.feelsLike)),
            windFact(
              texts,
              formats,
              current.windSpeed,
              direction: current.windDirection,
              gusts: strongestGust(
                hours.where(
                  (hour) => DateUtils.isSameDay(hour.time, today.date),
                ),
              ),
            ),
            Fact(texts.humidity, formats.percent(current.humidity)),
            Fact(texts.precipitation, formats.rain(today.precipitationSum)),
            Fact(texts.uvIndex, '${today.uvIndexMax?.round() ?? '–'}'),
          ]),
          const SizedBox(height: 28),
          SkyArc(
            SunPath.at(weather, now),
            moon: Moon.at(now),
            isSouthern: weather.isSouthern,
          ),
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
  const _DayRow(
    this.day, {
    super.key,
    required this.summary,
    required this.onTap,
  });

  final DailyWeather day;
  final String summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formats = Formats.of(context);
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
                        formats.weekday(day.date),
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        [
                          summary,
                          if (amount >= 0.05) formats.rain(amount),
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
                          formats.degrees(day.temperatureMax),
                          style: theme.textTheme.titleLarge,
                        ),
                        Container(
                          constraints: const BoxConstraints(minWidth: 48),
                          alignment: Alignment.centerRight,
                          child: Text(
                            formats.degrees(day.temperatureMin),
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
