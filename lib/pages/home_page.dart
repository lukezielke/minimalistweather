import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../models/weather_exception.dart';
import '../models/weather_report.dart';
import '../services/weather_report_loader.dart';
import '../widgets/loading_dots.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/soft_page_scroll_physics.dart';
import '../widgets/weather_text.dart';
import 'current_page.dart';
import 'forecast_page.dart';
import 'today_page.dart';

/// Loads the weather, keeps it fresh and shows it on three vertical pages.
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.loadReport = loadWeatherReport});

  /// Replaced by tests.
  final Future<WeatherReport> Function() loadReport;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _maxAge = Duration(minutes: 10);

  late final AppLifecycleListener _lifecycleListener;

  WeatherReport? _report;
  String? _errorMessage;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(onResume: _refreshIfStale);
    _load();
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      final report = await widget.loadReport();
      if (mounted) setState(() => _report = report);
    } catch (error, stackTrace) {
      log('Loading the weather failed', error: error, stackTrace: stackTrace);
      if (mounted) setState(() => _handleFailure(error));
    } finally {
      _loading = false;
    }
  }

  void _handleFailure(Object error) {
    // Today's report is still useful if only refreshing it failed.
    if (DateUtils.isSameDay(_report?.loadedAt, clock.now())) return;
    _report = null;
    _errorMessage = switch (error) {
      WeatherException(:final message) => message,
      _ => 'The weather could not be loaded. Are you online?',
    };
  }

  void _refreshIfStale() {
    // Without a report, the user decides when to try again. Doing it on resume
    // would reopen the permission dialog right after it was declined.
    final report = _report;
    if (report == null) return;
    if (clock.now().difference(report.loadedAt) > _maxAge) _load();
  }

  void _retry() {
    setState(() => _errorMessage = null);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_report case final report?) {
      return Scaffold(
        backgroundColor: Colors.grey[900],
        body: PageView(
          physics: const SoftPageScrollPhysics(),
          scrollDirection: Axis.vertical,
          onPageChanged: (_) => _refreshIfStale(),
          children: [
            CurrentPage(report: report),
            TodayPage(weather: report.weather),
            ForecastPage(weather: report.weather),
          ],
        ),
      );
    }
    return PageScaffold(
      builder: (_) => switch (_errorMessage) {
        final message? => _ErrorMessage(message, onRetry: _retry),
        null => const LoadingDots(),
      },
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage(this.message, {required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            WeatherText(
              message,
              size: 18,
              color: Colors.grey[700],
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: onRetry,
              child: WeatherText(
                'Try again',
                size: 18,
                color: Colors.blue[800],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
