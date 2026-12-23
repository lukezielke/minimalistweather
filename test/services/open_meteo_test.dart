import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minimal_weather/models/place.dart';
import 'package:minimal_weather/services/open_meteo.dart';

void main() {
  Future<List<Place>> search(Object response) => http.runWithClient(
    () => searchPlaces('Zür'),
    () => MockClient((request) async {
      expect(request.url.queryParameters['name'], 'Zür');
      return http.Response.bytes(utf8.encode(jsonEncode(response)), 200);
    }),
  );

  test('reads the found cities', () async {
    final places = await search({
      'results': [
        {
          'id': 2657896,
          'name': 'Zürich',
          'latitude': 47.37,
          'longitude': 8.55,
          'country': 'Switzerland',
          'admin1': 'Zurich',
        },
        {'id': 5, 'name': 'Monaco', 'latitude': 43, 'longitude': 7},
      ],
    });

    expect(places.first.name, 'Zürich');
    expect(places.first.region, 'Zurich, Switzerland');
    expect(places.last.region, isEmpty);
    expect(places.last.latitude, 43);
  });

  test('copes with no results', () async {
    expect(await search({'generationtime_ms': 0.1}), isEmpty);
  });
}
