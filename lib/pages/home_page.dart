import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../models/place.dart';
import '../models/settings.dart';
import '../services/saved_places.dart';
import '../services/saved_reports.dart';
import '../services/weather_report_loader.dart';
import '../state/app_settings.dart';
import '../state/place_weather.dart';
import '../state/places.dart';
import '../theme/sky_palette.dart';
import '../widgets/sky_page.dart';
import 'cities_page.dart';
import 'place_page.dart';

/// Shows the current location and the saved cities side by side.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.saved,
    this.readSaved = readSavedState,
    this.loadReport = loadWeatherReport,
    this.writePlaces = writeSavedPlaces,
    this.writeReport = writeSavedReport,
  });

  /// What the app remembers from the last time it ran, or null if that still
  /// has to be read with [readSaved].
  final SavedState? saved;
  final Future<SavedState> Function() readSaved;

  /// These are replaced by tests.
  final LoadReport loadReport;
  final Future<void> Function(List<Place> places) writePlaces;
  final SaveReport writeReport;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _pageController = PageController();
  late final AppLifecycleListener _lifecycleListener;
  late final Places _places;
  int _index = 0;
  bool _isFirstFrame = true;

  /// The hours that are picked on the timelines. They decide the colour of the
  /// page.
  final _pickedTimes = <PlaceWeather, DateTime>{};

  /// Keeps "in about 20 minutes" and the current hour right.
  late final Timer _minuteTimer;
  Language? _language;

  @override
  void initState() {
    super.initState();
    _places = Places(
      loadReport: widget.loadReport,
      savePlaces: widget.writePlaces,
      saveReport: widget.writeReport,
    );
    _lifecycleListener = AppLifecycleListener(
      // The open city may just have been removed on the page above.
      onResume: () => _places.items.elementAtOrNull(_index)?.loadIfStale(),
    );
    if (widget.saved case final saved?) {
      _places.restore(saved);
    } else {
      _restoreLater();
    }
    _places.items.first.loadIfStale();
    WidgetsBinding.instance.addPostFrameCallback((_) => _isFirstFrame = false);
    _minuteTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = SettingsScope.of(context).language;
    final location = _places.items.first;
    // The name of the city depends on the language.
    if (_language != null && _language != language && location.report != null) {
      location.load();
    }
    _language = language;
  }

  Future<void> _restoreLater() async {
    final saved = await widget.readSaved();
    if (mounted) _places.restore(saved);
  }

  @override
  void dispose() {
    _minuteTimer.cancel();
    _lifecycleListener.dispose();
    _pageController.dispose();
    _places.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _index = index);
    _places.items[index].loadIfStale();
  }

  SkyPalette _paletteOf(PlaceWeather item) {
    final report = item.report;
    if (report == null) {
      _pickedTimes.remove(item);
      return SkyPalette.neutral;
    }
    final hours = report.weather.next24Hours(clock.now());
    final picked = _pickedTimes[item];
    // Not found if nothing was picked, or if that hour has passed.
    final hour = hours.where((hour) => hour.time == picked).firstOrNull;
    return hour == null ? SkyPalette.ofNext(hours) : SkyPalette.ofHour(hour);
  }

  void _pick(PlaceWeather item, DateTime? time) {
    if (time == _pickedTimes[item]) return;
    setState(() {
      if (time == null) {
        _pickedTimes.remove(item);
      } else {
        _pickedTimes[item] = time;
      }
    });
  }

  /// Forgets what was picked on the pages that are no longer visible.
  void _onSettled(int index) {
    final shown = _places.items.elementAtOrNull(index);
    if (_pickedTimes.keys.any((item) => item != shown)) {
      setState(() => _pickedTimes.removeWhere((item, _) => item != shown));
    }
  }

  Future<void> _openCities() async {
    final shown = _places.items[_index];
    final picked = await Navigator.of(context).push<PlaceWeather>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CitiesPage(places: _places, shown: shown),
      ),
    );
    if (!mounted) return;
    // Stay on the same city, even if others before it were removed.
    final index = _places.items.indexOf(picked ?? shown);
    final target = index < 0 ? 0 : index;
    _pageController.jumpToPage(target);
    _onPageChanged(target);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _places,
      builder: (context, _) {
        final items = _places.items;
        return ListenableBuilder(
          listenable: Listenable.merge(items),
          builder: (context, _) => SkyPageView(
            controller: _pageController,
            pages: [for (final item in items) (item, _paletteOf(item))],
            // The colour of the start screen.
            initialPalette: SkyPalette.neutral,
            onPageChanged: _onPageChanged,
            onSettled: _onSettled,
            itemBuilder: (context, index) => PlacePage(
              key: ObjectKey(items[index]),
              weather: items[index],
              index: index,
              count: items.length,
              isLaunching: _isFirstFrame,
              pickedTime: _pickedTimes[items[index]],
              onTimePicked: (time) => _pick(items[index], time),
              onOpenCities: _openCities,
            ),
          ),
        );
      },
    );
  }
}
