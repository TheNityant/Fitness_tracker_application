import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rep_together/conversation_design.dart';

void main() {
  testWidgets('renders a table and keeps malformed text visible', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FormattedReply(
              text:
                  'Plan\n| Food | Protein |\n| :--- | ---: |\n| Tofu | 20 g |\n\n| incomplete | row',
            ),
          ),
        ),
      ),
    );
    expect(find.byType(Table), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('20 g'), findsOneWidget);
    expect(find.text('| incomplete | row'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('wraps long cells within a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(24),
            child: FormattedReply(
              text:
                  '| Meal | Estimated protein |\n| --- | --- |\n| Breakfast | Greek yogurt plus nuts and seeds provide approximately twenty grams |',
            ),
          ),
        ),
      ),
    );
    final table = tester.getRect(find.byType(Table));
    final content = tester.getRect(
      find.text(
        'Greek yogurt plus nuts and seeds provide approximately twenty grams',
      ),
    );
    expect(content.right, lessThanOrEqualTo(table.right));
    expect(content.height, greaterThan(24));
    expect(tester.takeException(), isNull);
  });
}
