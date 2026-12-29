import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../models/place.dart';
import '../models/weather_exception.dart';
import '../models/weather_report.dart';
import '../models/weather_warning.dart';
import '../services/location.dart' as location;
import '../services/saved_reports.dart';

typedef LoadReport = Future<WeatherReport> Function(Place? place);
typedef SaveReport = Future<void> Function(Place? place, SavedReport? report);

/// Loads the weather of one place and keeps it fresh.
class PlaceWeather extends ChangeNotifier {
  PlaceWeather(this.place, {required this._loadReport, required this._save});

  /// Older weather is loaded again.
  static const _freshAge = Duration(minutes: 10);

  /// Older weather is not shown at all.
  static const _maxAge = Duration(hours: 24);

  /// From this age on, the user should know that updating failed.
  static const _notableAge = Duration(hours: 1);

  /// Null for the current location.
  final Place? place;
  final LoadReport _loadReport;
  final SaveReport _save;

  bool _disposed = false;
  bool _updateFailed = false;
  bool _openedSettings = false;
  Future<bool>? _loading;

  WeatherReport? get report => _report;
  WeatherReport? _report;

  /// Only set while there is no [report].
  WeatherException? get error => _error;
  WeatherException? _error;

  /// Null while the name of the current location is unknown.
  String? get city => place?.name ?? _city;
  String? _city;

  /// When the weather was loaded, if it is notably old and can't be updated.
  DateTime? get outdatedSince {
    final report = _report;
    return report != null && _updateFailed && _ageOf(report) > _notableAge
        ? report.loadedAt
        : null;
  }

  Duration _ageOf(WeatherReport report) =>
      clock.now().difference(report.loadedAt);

  /// Shows the weather from the last time the app ran, until it is updated.
  void restore(SavedReport saved) {
    final report = WeatherReport(
      city: Future.value(saved.city),
      weather: saved.weather,
      loadedAt: saved.loadedAt,
    );
    if (_report != null || _ageOf(report) >= _maxAge) return;
    // Loading may have been faster than reading, but not successful.
    _updateFailed = _error != null;
    _error = null;
    _report = report;
    _city = saved.city.isEmpty ? null : saved.city;
    notifyListeners();
  }

  /// Loads the weather unless that is already happening. Returns whether it
  /// succeeded.
  Future<bool> load() => _loading ??= _load().whenComplete(() {
    _loading = null;
  });

  Future<bool> _load() async {
    _openedSettings = false;
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
    try {
      final last = _report?.weather.warnings;
      final report = await _loadReport(place);
      if (_disposed) return false;
      _report = report;
      _updateFailed = false;
      _showCity(report, last);
      notifyListeners();
      return true;
    } catch (error, stackTrace) {
      log('Loading the weather failed', error: error, stackTrace: stackTrace);
      if (!_disposed) _handleFailure(error);
      return false;
    }
  }

  Future<void> _showCity(
    WeatherReport report,
    List<WeatherWarning>? lastWarnings,
  ) async {
    final city = await report.city;
    if (_disposed || _report != report) return;
    // Warnings that couldn't be updated stay until they are over, but only
    // where they belong.
    if (report.weather.warnings == null && city == (this.city ?? '')) {
      _report = WeatherReport(
        city: report.city,
        weather: report.weather.copyWith(warnings: lastWarnings),
        loadedAt: report.loadedAt,
      );
    }
    _city = city.isEmpty ? null : city;
    notifyListeners();
    save();
  }

  /// Stores the weather for the next time the app runs.
  void save() {
    if (_report case final report?) {
      _save(place, (
        city: city ?? '',
        weather: report.weather,
        loadedAt: report.loadedAt,
      ));
    }
  }

  void deleteSaved() => _save(place, null);

  void _handleFailure(Object error) {
    // A recent report is still useful if only refreshing it failed.
    _updateFailed = true;
    _dropOldReport();
    if (_report == null) {
      _error = error is WeatherException
          ? error
          : const WeatherException(Failure.offline);
    }
    notifyListeners();
  }

  void _dropOldReport() {
    if (_report case final report? when _ageOf(report) >= _maxAge) {
      _report = null;
    }
  }

  /// Opens the system settings that can solve the [error].
  Future<void> openSettings() async {
    final page = _error?.failure.settings;
    if (page == null) return;
    _openedSettings = true;
    await location.openSettings(page);
  }

  /// Loads the weather if that hasn't been tried yet or was a while ago.
  void loadIfStale() {
    // After a failure, the user decides when to try again. Doing it on resume
    // would reopen the permission dialog right after it was declined.
    if (_error != null && !_openedSettings) return;
    if (_report case final report? when _ageOf(report) <= _freshAge) return;
    final hadReport = _report != null;
    _dropOldReport();
    if (hadReport && _report == null) notifyListeners();
    load();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
