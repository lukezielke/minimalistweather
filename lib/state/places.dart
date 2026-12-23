import 'package:flutter/foundation.dart';

import '../models/place.dart';
import 'place_weather.dart';

/// The current location, followed by the cities the user saved.
class Places extends ChangeNotifier {
  Places({required this._loadReport, required this._save})
    : _items = [PlaceWeather(null, _loadReport)];

  final LoadReport _loadReport;
  final Future<void> Function(List<Place> places) _save;
  final List<PlaceWeather> _items;

  List<PlaceWeather> get items => List.unmodifiable(_items);

  /// Adds the cities from the last time the app ran.
  void restore(List<Place> places) {
    for (final place in places) {
      if (_indexOf(place) < 0) _items.add(PlaceWeather(place, _loadReport));
    }
    notifyListeners();
  }

  /// Saves [place] if it is new. Returns its index in [items].
  int add(Place place) {
    final index = _indexOf(place);
    if (index >= 0) return index;
    _items.add(PlaceWeather(place, _loadReport));
    _changed();
    return _items.length - 1;
  }

  void remove(PlaceWeather item) {
    assert(item.place != null, 'The current location stays.');
    if (!_items.remove(item)) return;
    _changed();
    // Its page may still be on screen until the next frame.
    Future(item.dispose);
  }

  int _indexOf(Place place) => _items.indexWhere((item) => item.place == place);

  void _changed() {
    notifyListeners();
    _save([for (final item in _items) ?item.place]);
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }
}
