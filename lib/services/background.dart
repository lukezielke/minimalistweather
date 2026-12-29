import 'dart:convert';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:home_widget/home_widget.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:workmanager/workmanager.dart';

import '../l10n/app_localizations.dart';
import '../state/app_settings.dart';
import '../text/outside_content.dart';
import 'city.dart';
import 'saved_reports.dart';
import 'saved_settings.dart';
import 'weather_report_loader.dart';

/// The widget on the home screen and the morning message, which show the
/// weather at the current location outside of the app. Only on Android.
bool get hasOutside => defaultTargetPlatform == TargetPlatform.android;

const _task = 'refresh_outside';
const _widget = 'org.luke.weather.WeatherWidget';
const _messageId = 1;

/// These are stored with the data of the widget, which is not backed up.
const _contentKey = 'content';
const _positionKey = 'position';

const _permissions = MethodChannel('org.luke.weather/permissions');
final _notifications = FlutterLocalNotificationsPlugin();

typedef OutsideStatus = ({
  bool hasWidget,
  bool canNotify,
  bool followsLocation,
});

Future<OutsideStatus> readOutsideStatus() async => (
  hasWidget: await _hasWidget(),
  canNotify: await _canNotify(),
  followsLocation: await _followsLocation(),
);

/// Permissions can only be taken away there.
Future<void> openAppSettings() => Geolocator.openAppSettings();

Future<bool> _hasWidget() async =>
    (await HomeWidget.getInstalledWidgets()).isNotEmpty;

Future<bool> _followsLocation() async =>
    await Geolocator.checkPermission() == LocationPermission.always;

AndroidFlutterLocalNotificationsPlugin? get _android =>
    _notifications.resolvePlatformSpecificImplementation();

Future<void> addWidget() =>
    HomeWidget.requestPinWidget(qualifiedAndroidName: _widget);

/// Returns whether the app may send notifications.
Future<bool> askToNotify() => _askOrOpenSettings(
  () async => await _android?.requestNotificationsPermission() ?? false,
);

/// Android asks for this in two steps: first while the app is open, then all
/// the time.
Future<bool> askToFollowLocation() async {
  if (await Geolocator.checkPermission() == LocationPermission.denied &&
      await Geolocator.requestPermission() == LocationPermission.denied) {
    return false;
  }
  return _askOrOpenSettings(
    () async =>
        await _permissions.invokeMethod<bool>('requestBackgroundLocation') ??
        false,
  );
}

/// After it was declined twice, Android doesn't show the question any more and
/// answers at once. It can then only be allowed in the system settings.
Future<bool> _askOrOpenSettings(Future<bool> Function() ask) async {
  final time = Stopwatch()..start();
  if (await ask()) return true;
  if (time.elapsedMilliseconds < 500) await openAppSettings();
  return false;
}

Future<void> _lastSync = Future.value();

/// Brings the widget, the message and the hourly updates in line with the
/// settings and the stored weather. Called by the open app.
Future<void> syncOutside() {
  if (!hasOutside) return Future.value();
  return _lastSync = _lastSync.then((_) => _sync()).catchError((
    Object error,
    StackTrace stackTrace,
  ) {
    log('Updating outside failed', error: error, stackTrace: stackTrace);
  });
}

Future<void> _sync() async {
  if (!await _isUsed()) return _stop();
  try {
    final position = await Geolocator.getLastKnownPosition();
    if (position != null) await _savePosition(_roughly(position));
  } catch (error) {
    // Without permission, there is no weather for the location either.
    log('No position to store', error: error);
  }
  await Workmanager().initialize(backgroundMain);
  await Workmanager().registerPeriodicTask(
    _task,
    _task,
    frequency: const Duration(hours: 1),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
  await _show();
}

Future<bool> _isUsed() async =>
    await _hasWidget() ||
    appSettings.value.messageMinutes != null && await _canNotify();

Future<bool> _canNotify() async =>
    await _android?.areNotificationsEnabled() ?? false;

Future<void> _stop() async {
  await Workmanager().cancelByUniqueName(_task);
  await _initializeNotifications();
  await _notifications.cancel(id: _messageId);
  await HomeWidget.saveWidgetData<String>(_contentKey, null);
  await HomeWidget.saveWidgetData<String>(_positionKey, null);
}

@pragma('vm:entry-point')
void backgroundMain() => Workmanager().executeTask((_, _) async {
  try {
    appSettings.value = await readSettings();
    if (await _isUsed()) {
      await _load();
    } else {
      await _stop();
    }
  } catch (error, stackTrace) {
    // It is tried again in an hour. Until then, the stored forecast is shown.
    log('Loading outside failed', error: error, stackTrace: stackTrace);
    await _show();
  }
  return true;
});

typedef _Position = ({double latitude, double longitude});

Future<void> _load() async {
  final stored = await _readPosition();
  final position = await _findPosition() ?? stored;
  if (position == null) return;
  var weather = await fetchAllWeather(position.latitude, position.longitude);
  final loadedAt = clock.now();
  var city = await fetchCityName(
    position.latitude,
    position.longitude,
    locale: appSettings.value.language.locale,
  );
  final last = await readSavedReport(null);
  if (city.isEmpty && position == stored) city = last?.city ?? '';
  // Warnings that couldn't be updated stay until they are over.
  if (weather.warnings == null && city == last?.city) {
    weather = weather.copyWith(warnings: last?.weather.warnings);
  }
  await _savePosition(position);
  await writeSavedReport(null, (
    city: city,
    weather: weather,
    loadedAt: loadedAt,
  ));
  await _show();
}

/// Null if the app may not know it in the background, or can't find it.
Future<_Position?> _findPosition() async {
  try {
    if (!await _followsLocation()) return null;
    return _roughly(
      await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 30),
        ),
      ),
    );
  } catch (error) {
    log('No position in the background', error: error);
    return null;
  }
}

/// Within about a kilometre.
_Position _roughly(Position position) => (
  latitude: double.parse(position.latitude.toStringAsFixed(2)),
  longitude: double.parse(position.longitude.toStringAsFixed(2)),
);

Future<_Position?> _readPosition() async {
  final text = await HomeWidget.getWidgetData<String>(_positionKey);
  final parts = text?.split(',').map(double.parse).toList();
  return parts == null ? null : (latitude: parts[0], longitude: parts[1]);
}

Future<void> _savePosition(_Position position) => HomeWidget.saveWidgetData(
  _positionKey,
  '${position.latitude},${position.longitude}',
);

/// Shows the stored weather of the current location.
Future<void> _show() async {
  final report = await readSavedReport(null);
  if (report == null) return;
  await HomeWidget.saveWidgetData(
    _contentKey,
    jsonEncode(widgetContentOf(report, appSettings.value)),
  );
  await HomeWidget.updateWidget(qualifiedAndroidName: _widget);
  await _scheduleMessage(report);
}

Future<void> _scheduleMessage(SavedReport report) async {
  await _initializeNotifications();
  final message = nextMessageOf(report, appSettings.value, clock.now());
  final waiting = await _notifications.pendingNotificationRequests();
  for (final request in waiting) {
    // Android can be some minutes late. Then this must not be replaced by the
    // message of the next day.
    final at = DateTime.tryParse(request.payload ?? '');
    final now = clock.now();
    if (appSettings.value.messageMinutes != null &&
        at != null &&
        !at.isAfter(now) &&
        now.difference(at) < const Duration(hours: 2)) {
      return;
    }
  }
  if (message == null) return _notifications.cancel(id: _messageId);
  final texts = lookupAppLocalizations(appSettings.value.language.locale);
  await _notifications.zonedSchedule(
    id: _messageId,
    title: message.title,
    body: message.body,
    payload: message.at.toUtc().toIso8601String(),
    // Just a moment in time, so the time zone doesn't matter.
    scheduledDate: tz.TZDateTime.from(message.at, tz.UTC),
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        'morning',
        texts.morningMessage,
        styleInformation: const BigTextStyleInformation(''),
      ),
    ),
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
  );
}

Future<void> _initializeNotifications() => _notifications.initialize(
  settings: const InitializationSettings(
    android: AndroidInitializationSettings('ic_message'),
  ),
);
