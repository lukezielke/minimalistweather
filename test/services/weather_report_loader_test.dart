import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding_platform_interface/geocoding_platform_interface.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minimal_weather/models/place.dart';
import 'package:minimal_weather/models/weather_exception.dart';
import 'package:minimal_weather/models/weather_report.dart';
import 'package:minimal_weather/services/weather_report_loader.dart';

import '../weather_fixture.dart';

void main() {
  late _FakeGeolocator geolocator;
  late _FakeGeocoding geocoding;
  late List<http.Request> requests;
  late int statusCode;
  late Future<http.Response> Function() airResponse;
  late Future<http.Response> Function() alertResponse;

  http.Request forecastRequestOf(List<http.Request> requests) =>
      requests.lastWhere((r) => r.url.host == 'api.open-meteo.com');

  setUp(() {
    GeolocatorPlatform.instance = geolocator = _FakeGeolocator();
    geocoding = _FakeGeocoding();
    GeocodingPlatformFactory.instance = _FakeGeocodingFactory(geocoding);
    requests = [];
    statusCode = 200;
    alertResponse = () async => http.Response('{"alerts": []}', 200);
    airResponse = () async => http.Response(
      '{"hourly": {"time": ["2026-12-23T00:00"], "european_aqi": [42], '
      '"birch_pollen": [null]}}',
      200,
    );
  });

  Future<WeatherReport> load([Place? place]) => http.runWithClient(
    () => loadWeatherReport(place),
    () => MockClient((request) async {
      requests.add(request);
      if (request.url.host.startsWith('air-quality')) return airResponse();
      if (request.url.host == 'api.brightsky.dev') return alertResponse();
      final body = jsonEncode(weatherJson(DateTime(2026, 12, 23)));
      return http.Response(body, statusCode);
    }),
  );

  Matcher throwsFailure(Failure failure) => throwsA(
    isA<WeatherException>().having((e) => e.failure, 'failure', failure),
  );

  test('loads the weather and city at the current position', () async {
    final report = await load();

    expect(await report.city, 'Berlin');
    expect(report.weather.daily, hasLength(7));
    expect(forecastRequestOf(requests).url.host, 'api.open-meteo.com');
    expect(forecastRequestOf(requests).url.queryParameters['latitude'], '52.5');
    expect(
      forecastRequestOf(requests).url.queryParameters['longitude'],
      '13.4',
    );
  });

  test('loads a saved city without using the location', () async {
    geolocator.serviceEnabled = false;

    final report = await load(tokyo);

    expect(await report.city, 'Tokyo');
    expect(forecastRequestOf(requests).url.queryParameters['latitude'], '35.7');
    expect(
      forecastRequestOf(requests).url.queryParameters['longitude'],
      '139.7',
    );
  });

  test('falls back to the region outside of cities', () async {
    geocoding.lookup = () async => const [
      Placemark(locality: '', administrativeArea: 'Brandenburg'),
    ];

    expect(await (await load()).city, 'Brandenburg');
  });

  test('still loads the weather if the city lookup fails', () async {
    geocoding.lookup = () async => throw Exception('no geocoder');

    final report = await load();

    expect(await report.city, isEmpty);
    expect(report.weather.daily, hasLength(7));
  });

  test('does not wait for a slow city lookup', () async {
    final placemarks = Completer<List<Placemark>>();
    geocoding.lookup = () => placemarks.future;

    final report = await load();

    placemarks.complete(const [Placemark(locality: 'Berlin')]);
    expect(await report.city, 'Berlin');
  });

  test('asks for permission if necessary', () async {
    geolocator
      ..permission = LocationPermission.denied
      ..requestedPermission = LocationPermission.whileInUse;

    expect(await (await load()).city, 'Berlin');
  });

  test('explains why the position is not available', () async {
    geolocator.permission = LocationPermission.denied;
    await expectLater(load(), throwsFailure(Failure.locationDenied));

    geolocator.permission = LocationPermission.deniedForever;
    await expectLater(load(), throwsFailure(Failure.locationBlocked));

    geolocator.serviceEnabled = false;
    await expectLater(load(), throwsFailure(Failure.locationOff));
  });

  test('loads the air as well', () async {
    expect((await load()).weather.air?.hours.single.index, 42);
  });

  test('does without the air if it fails or takes long', () async {
    airResponse = () async => http.Response('', 500);
    expect((await load()).weather.air, isNull);

    airResponse = () => Completer<http.Response>().future;
    expect((await load()).weather.air, isNull);
  });

  group('warnings', () {
    http.Request? alertRequest() => requests
        .where((request) => request.url.host == 'api.brightsky.dev')
        .firstOrNull;
    const place = Place(
      id: 3,
      name: 'Potsdam',
      region: '',
      latitude: 52.39886,
      longitude: 13.06566,
    );

    test('are loaded with a rough position', () async {
      alertResponse = () async => http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'alerts': [
              alertJson(
                onset: '2026-12-23T18:00:00+01:00',
                expires: '2026-12-24T03:00:00+01:00',
              ),
              alertJson(
                code: 51,
                severity: 'minor',
                onset: '2026-12-23T18:00:00+01:00',
                expires: '2026-12-24T03:00:00+01:00',
              ),
            ],
          }),
        ),
        200,
      );

      final warning = (await load(place)).weather.warnings!.single;

      expect(warning.texts['de']!.event, 'STURMBÖEN');
      expect(warning.start, DateTime.utc(2026, 12, 23, 17));
      expect(alertRequest()!.url.queryParameters, {
        'lat': '52.40',
        'lon': '13.07',
      });
    });

    test('are not asked for far from Germany', () async {
      expect((await load(tokyo)).weather.warnings, isEmpty);
      expect(alertRequest(), isNull);
    });

    test('are empty just across the border', () async {
      alertResponse = () async => http.Response('{"detail": ""}', 404);
      expect((await load(place)).weather.warnings, isEmpty);
    });

    test('are unknown if they fail or take long', () async {
      alertResponse = () async => http.Response('', 500);
      expect((await load(place)).weather.warnings, isNull);

      alertResponse = () async => http.Response('<html>', 200);
      expect((await load(place)).weather.warnings, isNull);

      alertResponse = () => Completer<http.Response>().future;
      expect((await load(place)).weather.warnings, isNull);
    });
  });

  test('uses the last position only if it is recent', () async {
    geolocator.last = _position(
      latitude: 48.2,
      time: DateTime.now().subtract(const Duration(minutes: 5)),
    );
    await load();
    expect(forecastRequestOf(requests).url.queryParameters['latitude'], '48.2');

    geolocator.last = _position(
      latitude: 48.2,
      time: DateTime.now().subtract(const Duration(minutes: 20)),
    );
    await load();
    expect(forecastRequestOf(requests).url.queryParameters['latitude'], '52.5');
  });

  test('gives up if there is no position in time', () async {
    geolocator.error = TimeoutException('no fix');

    await expectLater(load(), throwsFailure(Failure.noPosition));
    expect(geolocator.settings?.timeLimit, isNotNull);
  });

  test('reports an unavailable weather service', () async {
    statusCode = 503;

    await expectLater(load(), throwsFailure(Failure.serviceDown));
  });
}

Position _position({required double latitude, required DateTime time}) =>
    Position(
      latitude: latitude,
      longitude: 13.4,
      timestamp: time,
      accuracy: 1,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

class _FakeGeolocator extends GeolocatorPlatform {
  bool serviceEnabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission requestedPermission = LocationPermission.denied;
  Exception? error;
  LocationSettings? settings;
  Position? last;

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => last;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async => requestedPermission;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    settings = locationSettings;
    if (error case final error?) throw error;
    return _position(latitude: 52.5, time: DateTime(2026));
  }
}

class _FakeGeocodingFactory extends GeocodingPlatformFactory {
  _FakeGeocodingFactory(this.geocoding);

  final Geocoding geocoding;

  @override
  Geocoding createGeocoding(GeocodingCreationParams params) => geocoding;
}

class _FakeGeocoding extends Geocoding {
  _FakeGeocoding() : super.implementation(GeocodingCreationParams());

  Future<List<Placemark>> Function() lookup = () async => const [
    Placemark(locality: 'Berlin'),
  ];

  @override
  Future<List<Placemark>> placemarkFromCoordinates(
    double latitude,
    double longitude, {
    Locale? locale,
  }) => lookup();
}
