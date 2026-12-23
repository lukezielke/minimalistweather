import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/widgets/soft_page_scroll_physics.dart';

void main() {
  testWidgets('page changes settle quickly', (tester) async {
    final controller = PageController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: PageView(
          controller: controller,
          scrollDirection: Axis.vertical,
          physics: const SoftPageScrollPhysics(),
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
