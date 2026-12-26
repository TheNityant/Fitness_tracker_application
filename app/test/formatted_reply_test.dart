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
                  'Plan\\n| Food | Protein |\\n| :--- | ---: |\\n| Tofu | 20 g |\\n\\n| incomplete | row',
            ),
          ),
        ),
      ),
    );
    expect(find.byType(DataTable), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('20 g'), findsOneWidget);
    expect(find.text('| incomplete | row'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
