import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/widgets/format.dart';
import 'package:minimal_weather/widgets/hourly_chart.dart';

import '../weather_fixture.dart';

void main() {
  final hours = weatherOf(
    weatherJson(
      DateTime(2026, 12, 23),
      temperatures: {for (var i = 0; i < 48; i++) i: i.toDouble()},
      codes: {12: 63},
    ),
  ).next24Hours(DateTime.utc(2026, 12, 23));

  Future<Rect> pump(WidgetTester tester) async {
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                StatefulBuilder(
                  builder: (_, setState) => HourlyChart(
                    hours: hours,
                    startsNow: true,
                    selected: selected,
                    onSelected: (index) => setState(() => selected = index),
                  ),
                ),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      ),
    );
    return tester.getRect(
      find.descendant(
        of: find.byType(GestureDetector),
        matching: find.byType(CustomPaint),
      ),
    );
  }

  testWidgets('a tap or sideways drag picks an hour', (tester) async {
    final chart = await pump(tester);
    expect(find.text('Now, 5% rain'), findsOneWidget);

    await tester.tapAt(chart.topLeft + Offset(chart.width * 12 / 23, 40));
    await tester.pump();
    expect(find.text('12:00, 80% rain'), findsOneWidget);

    await tester.dragFrom(chart.center, Offset(chart.width, 0));
    await tester.pump();
    expect(find.text('23:00, 5% rain'), findsOneWidget);
  });

  testWidgets('dragging down still scrolls', (tester) async {
    final chart = await pump(tester);

    await tester.dragFrom(chart.center, const Offset(0, -200));
    await tester.pump();

    expect(tester.getTopLeft(find.byType(HourlyChart)).dy, lessThan(-100));
    expect(find.text('Now, 5% rain'), findsOneWidget);
  });

  testWidgets('works as a slider for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);

    final node = tester.getSemantics(find.bySemanticsLabel('Hour'));
    expect(
      node,
      isSemantics(
        isSlider: true,
        value: 'Now, 0°, Cloudy, 5% rain',
        increasedValue: '01:00, 1°, Cloudy, 5% rain',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    semantics.dispose();
  });

  test('formats numbers', () {
    expect(formatDegrees(-0.4), '0°');
    expect(formatDegrees(-3.6), '−4°');
    expect(formatMillimetres(0.04), '0 mm');
    expect(formatMillimetres(0.35), '0.4 mm');
    expect(formatMillimetres(12.6), '13 mm');
  });
}
