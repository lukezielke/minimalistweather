import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minimal_weather/animations/widget_dot_fade.dart';
import 'package:minimal_weather/mainpage.dart';
import 'package:minimal_weather/models/weather.dart';
import 'package:minimal_weather/screens/details.dart';
import 'package:minimal_weather/screens/forecast.dart';
import 'package:minimal_weather/screens/start.dart';

import 'weather_json.dart';

void main() {
  final weather = Weather.fromJson(weatherJson(DateTime.now()));

  setUpAll(() {
    // Leave font downloads pending, so tests run offline with the test font.
    GoogleFonts.config.httpClient = MockClient(
      (_) => Completer<http.Response>().future,
    );
  });

  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    // The test font is wider than Open Sans, so use a large screen.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: page));
    await tester.pump();
  }

  testWidgets('Start shows the city and current weather', (tester) async {
    await pumpPage(
      tester,
      Start(city: Future.value('Berlin'), weather: Future.value(weather)),
    );

    expect(find.text('Berlin'), findsOneWidget);
    expect(
      find.text('${weather.hourlyFrom(DateTime.now()).first.temperature}°'),
      findsOneWidget,
    );
    expect(find.text('Cloudy'), findsOneWidget);
  });

  testWidgets('Details shows the values of the day', (tester) async {
    await pumpPage(tester, Details(weather: Future.value(weather)));

    expect(find.text('21.0°/-5.0°'), findsOneWidget);
    expect(find.text('08:15'), findsOneWidget);
    expect(find.text('15:55'), findsOneWidget);
    expect(find.text('1.2mm'), findsOneWidget);
    expect(find.text('0.8'), findsOneWidget);
    expect(find.text('40%'), findsWidgets);
  });

  testWidgets('Forecast shows the next six days', (tester) async {
    await pumpPage(tester, Forecast(weather: Future.value(weather)));

    expect(find.text('Rain'), findsNWidgets(6));
    expect(find.text('20.0°/-5.0°'), findsNothing);
    expect(find.text('21.0°/-4.0°'), findsOneWidget);
    expect(find.text('26.0°/1.0°'), findsOneWidget);
  });

  testWidgets('shows a loading indicator, then errors', (tester) async {
    final weather = Completer<Weather>();
    await pumpPage(tester, Forecast(weather: weather.future));
    expect(find.byType(WidgetDotFade), findsOneWidget);

    weather.completeError('Location services are disabled.');
    await tester.pump();
    await tester.pump();
    expect(find.byType(WidgetDotFade), findsNothing);
    expect(find.text('Location services are disabled.'), findsOneWidget);
  });

  testWidgets('page changes settle quickly', (tester) async {
    final controller = PageController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: PageView(
          controller: controller,
          scrollDirection: Axis.vertical,
          physics: const CustomPageViewScrollPhysics(),
          children: const [Text('first'), Text('second'), Text('third')],
        ),
      ),
    );

    await tester.fling(find.byType(PageView), const Offset(0, -300), 1000);
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 3),
    );

    expect(controller.page, 1);
  });
}
