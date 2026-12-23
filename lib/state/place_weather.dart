import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../models/place.dart';
import '../models/weather_exception.dart';
import '../models/weather_report.dart';

typedef LoadReport = Future<WeatherReport> Function(Place? place);

/// Loads the weather of one place and keeps it fresh.
class PlaceWeather extends ChangeNotifier {
  PlaceWeather(this.place, this._loadReport);

  static const _maxAge = Duration(minutes: 10);

  /// Null for the current location.
  final Place? place;
  final LoadReport _loadReport;

  bool _disposed = false;
  Future<bool>? _loading;

  WeatherReport? get report => _report;
  WeatherReport? _report;

  /// Only set while there is no [report].
  String? get errorMessage => _errorMessage;
  String? _errorMessage;

  /// Null while the name of the current location is unknown.
  String? get city => place?.name ?? _city;
  String? _city;

  /// Loads the weather unless that is already happening. Returns whether it
  /// succeeded.
  Future<bool> load() => _loading ??= _load().whenComplete(() {
    _loading = null;
  });

  Future<bool> _load() async {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
    try {
      final report = await _loadReport(place);
      if (_disposed) return false;
      _report = report;
      _showCity(report);
      notifyListeners();
      return true;
    } catch (error, stackTrace) {
      log('Loading the weather failed', error: error, stackTrace: stackTrace);
      if (!_disposed) _handleFailure(error);
      return false;
    }
  }

  Future<void> _showCity(WeatherReport report) async {
    final city = await report.city;
    if (_disposed || _report != report) return;
    _city = city.isEmpty ? null : city;
    notifyListeners();
  }

  void _handleFailure(Object error) {
    // Today's report is still useful if only refreshing it failed.
    if (_report case final report?) {
      final loaded = report.weather.localTime(report.loadedAt);
      final now = report.weather.localTime(clock.now());
      if (loaded.day == now.day && now.difference(loaded).inDays == 0) return;
    }
    _report = null;
    _errorMessage = switch (error) {
      WeatherException(:final message) => message,
      _ => 'The weather could not be loaded. Are you online?',
    };
    notifyListeners();
  }

  /// Loads the weather if that hasn't been tried yet or was a while ago.
  void loadIfStale() {
    // After a failure, the user decides when to try again. Doing it on resume
    // would reopen the permission dialog right after it was declined.
    if (_errorMessage != null) return;
    final report = _report;
    if (report == null || clock.now().difference(report.loadedAt) > _maxAge) {
      load();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
