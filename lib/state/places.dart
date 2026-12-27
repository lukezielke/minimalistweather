import 'package:flutter/foundation.dart';

import '../models/place.dart';
import '../services/saved_reports.dart';
import 'place_weather.dart';

/// The current location, followed by the cities the user saved.
class Places extends ChangeNotifier {
  Places({
    required this._loadReport,
    required this._savePlaces,
    required this._saveReport,
  }) {
    _items.add(_create(null));
  }

  final LoadReport _loadReport;
  final Future<void> Function(List<Place> places) _savePlaces;
  final SaveReport _saveReport;
  final _items = <PlaceWeather>[];

  /// The city that was removed last, and where it was, while that can still be
  /// undone.
  ({PlaceWeather item, int index})? _removed;

  List<PlaceWeather> get items => List.unmodifiable(_items);

  PlaceWeather? get removed => _removed?.item;

  /// The [items] and, in its old position, the [removed] city.
  List<PlaceWeather> get itemsAndRemoved => switch (_removed) {
    (:final item, :final index) => [..._items]..insert(index, item),
    null => [..._items],
  };

  PlaceWeather _create(Place? place) =>
      PlaceWeather(place, loadReport: _loadReport, save: _saveReport);

  /// Adds the cities and weather from the last time the app ran.
  void restore(SavedState saved) {
    for (final place in saved.places) {
      if (_indexOf(place) < 0) _items.add(_create(place));
    }
    for (final item in _items) {
      if (saved.reports[item.place?.id] case final report?) {
        item.restore(report);
      }
    }
    notifyListeners();
  }

  /// Saves [place] if it is new. Returns its index in [items].
  int add(Place place) {
    final index = _indexOf(place);
    if (index >= 0) return index;
    // It may be this one, which now gets a new entry.
    forgetRemoved();
    _items.add(_create(place));
    _changed();
    return _items.length - 1;
  }

  /// Removes [item], which can be undone until [forgetRemoved] is called.
  void remove(PlaceWeather item) {
    assert(item.place != null, 'The current location stays.');
    forgetRemoved();
    final index = _items.indexOf(item);
    if (index < 0) return;
    _items.removeAt(index);
    _removed = (item: item, index: index);
    item.deleteSaved();
    _changed();
  }

  void undoRemove() {
    final removed = _removed;
    if (removed == null) return;
    _removed = null;
    _items.insert(removed.index, removed.item);
    removed.item.save();
    _changed();
  }

  /// Removes the [removed] city for good.
  void forgetRemoved() {
    final item = removed;
    if (item == null) return;
    _removed = null;
    // Again, as it may have been loaded and stored in the meantime.
    item.deleteSaved();
    item.dispose();
  }

  /// Moves a city within [itemsAndRemoved]. The current location stays first.
  void move(int from, int to) {
    assert(from > 0 && to > 0, 'The current location stays first.');
    final all = itemsAndRemoved;
    all.insert(to, all.removeAt(from));
    if (removed case final item?) {
      _removed = (item: item, index: all.indexOf(item));
      all.remove(item);
    }
    _items.setAll(0, all);
    _changed();
  }

  int _indexOf(Place place) => _items.indexWhere((item) => item.place == place);

  void _changed() {
    notifyListeners();
    _savePlaces([for (final item in _items) ?item.place]);
  }

  @override
  void dispose() {
    for (final item in itemsAndRemoved) {
      item.dispose();
    }
    super.dispose();
  }
}
