import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/weather.dart';
import 'package:minimal_weather/models/weather_report.dart';
import 'package:minimal_weather/pages/current_page.dart';
import 'package:minimal_weather/pages/forecast_page.dart';
import 'package:minimal_weather/pages/today_page.dart';

import '../weather_fixture.dart';

void main() {
  final weather = Weather.fromJson(weatherJson(DateTime.now()));

  setUpAll(disableFontDownloads);

  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    // The test font is wider than Open Sans, so use a large screen.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: page));
  }

  testWidgets('CurrentPage shows the city and current weather', (tester) async {
    final report = WeatherReport(
      city: Future.value('Berlin'),
      weather: weather,
      loadedAt: DateTime.now(),
    );
    await pumpPage(tester, CurrentPage(report: report));
    await tester.pump();

    final current = weather.hourlyFrom(DateTime.now()).first;
    expect(find.text('Berlin'), findsOneWidget);
    expect(find.text('${current.temperature}°'), findsOneWidget);
    expect(find.text('Cloudy'), findsOneWidget);
  });

  testWidgets('TodayPage shows the values of the day', (tester) async {
    await pumpPage(tester, TodayPage(weather: weather));

    expect(find.text('21.0°/-5.0°'), findsOneWidget);
    expect(find.text('08:15'), findsOneWidget);
    expect(find.text('15:55'), findsOneWidget);
    expect(find.text('1.2mm'), findsOneWidget);
    expect(find.text('0.8'), findsOneWidget);
    expect(find.text('40%'), findsWidgets);
  });

  testWidgets('ForecastPage shows the next six days', (tester) async {
    await pumpPage(tester, ForecastPage(weather: weather));

    expect(find.text('Rain'), findsNWidgets(6));
    expect(find.text('20.0°/-5.0°'), findsNothing);
    expect(find.text('21.0°/-4.0°'), findsOneWidget);
    expect(find.text('26.0°/1.0°'), findsOneWidget);
  });
}
