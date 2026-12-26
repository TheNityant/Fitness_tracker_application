import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:rep_together/api.dart';
import 'package:rep_together/model.dart';
import 'package:rep_together/store.dart';
import 'package:rep_together/ui.dart';
import 'package:rep_together/crew_chat.dart';

class CircleApi extends FitnessApi {
  CircleApi() : super(base: 'https://example.invalid/api');
  final sent = Completer<dynamic>();
  int reads = 0;
  @override
  Future<dynamic> request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    if (path.startsWith('/crew?')) {
      return {
        'id': 'one',
        'name': 'Our circle',
        'sharing': true,
        'canDelete': true,
        'chatFeatures': true,
      };
    }
    if (method == 'POST') return sent.future;
    reads++;
    return [
      {
        'id': 'hello',
        'body': 'A little walk?',
        'name': 'Friend',
        'mine': false,
        'created_at': '2026-12-26T09:00:00Z',
      },
    ];
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tz.initializeTimeZones();
  });
  testWidgets(
    'circle polls quietly and keeps optimistic message in place on a narrow phone',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = CircleApi();
      final s = AppStore(await SharedPreferences.getInstance(), api);
      s.profile = const Profile(name: 'Guest');
      await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(Home))).push(
        MaterialPageRoute<void>(
          builder: (_) => CrewChat(store: s, circleId: 'one'),
        ),
      );
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(find.text('A little walk?'));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(api.reads, greaterThan(1));
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(tester.getTopLeft(find.text('A little walk?')), before);
      await tester.enterText(find.byType(TextField), 'See you there');
      await tester.tap(find.byTooltip('Send message'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('See you there'), findsWidgets);
      expect(find.text('Sending…'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      api.sent.complete([
        {'id': 'mine', 'body': 'See you there', 'name': 'Guest', 'mine': true},
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Sending…'), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      await tester.tap(find.byTooltip('Circle options'));
      await tester.pumpAndSettle();
      expect(find.text('View & copy invite'), findsOneWidget);
      expect(find.text('Leave circle'), findsOneWidget);
      expect(find.text('Delete circle for everyone'), findsOneWidget);
      expect(tester.takeException(), null);
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    },
  );
  testWidgets(
    'conversations lead the circles page and all joined circles are visible',
    (tester) async {
      final s = AppStore(
        await SharedPreferences.getInstance(),
        FitnessApi(base: 'https://example.invalid/api'),
      );
      s.profile = const Profile(name: 'Guest');
      s.circles = [
        {'id': 'one', 'name': 'Morning walkers'},
        {'id': 'two', 'name': 'Weekend movers'},
      ];
      await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Circles'));
      await tester.pumpAndSettle();
      expect(find.text('Your conversations'), findsOneWidget);
      expect(find.text('Morning walkers'), findsOneWidget);
      expect(find.text('Weekend movers'), findsOneWidget);
      expect(find.text('Up to 8 friends'), findsNothing);
      expect(find.text('Copy crew invite'), findsNothing);
      expect(tester.takeException(), null);
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    },
  );
}
