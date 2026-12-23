import 'package:flutter/material.dart';

import '../models/place.dart';
import '../services/saved_places.dart';
import '../services/weather_report_loader.dart';
import '../state/place_weather.dart';
import '../state/places.dart';
import 'cities_page.dart';
import 'place_page.dart';

/// Shows the current location and the saved cities side by side.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.loadReport = loadWeatherReport,
    this.readPlaces = readSavedPlaces,
    this.writePlaces = writeSavedPlaces,
  });

  /// These are replaced by tests.
  final LoadReport loadReport;
  final Future<List<Place>> Function() readPlaces;
  final Future<void> Function(List<Place> places) writePlaces;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _pageController = PageController();
  late final AppLifecycleListener _lifecycleListener;
  late final Places _places;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _places = Places(loadReport: widget.loadReport, save: widget.writePlaces);
    _lifecycleListener = AppLifecycleListener(
      // The open city may just have been removed on the page above.
      onResume: () => _places.items.elementAtOrNull(_index)?.loadIfStale(),
    );
    _places.items.first.load();
    _restorePlaces();
  }

  Future<void> _restorePlaces() async {
    final places = await widget.readPlaces();
    if (mounted) _places.restore(places);
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _pageController.dispose();
    _places.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _index = index);
    _places.items[index].loadIfStale();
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
        return PageView.builder(
          controller: _pageController,
          onPageChanged: _onPageChanged,
          itemCount: items.length,
          itemBuilder: (context, index) => PlacePage(
            key: ObjectKey(items[index]),
            weather: items[index],
            index: index,
            count: items.length,
            onOpenCities: _openCities,
          ),
        );
      },
    );
  }
}
