import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:rep_together/api.dart';
import 'package:rep_together/model.dart';
import 'package:rep_together/store.dart';
import 'package:rep_together/ui.dart';
import 'package:rep_together/journey_cards.dart';

Activity move(String id, String date) =>
    Activity(id: id, clientId: id, kind: 'Walk', minutes: 10, date: date);
void main() {
  test(
    'week comparison uses equal elapsed days, unique dates and no future logs',
    () {
      final stats = ProgressStats([
        move('a', '2026-12-21'),
        move('b', '2026-12-22'),
        move('c', '2026-12-22'),
        move('d', '2026-12-14'),
        move('e', '2026-12-20'),
        move('f', '2026-12-27'),
      ], DateTime(2026, 12, 22));
      expect(stats.weeklyDays, 2);
      expect(stats.previousWeekDays, 1);
      expect(stats.weeklyInsight, contains('1 more movement day'));
      expect(
        ProgressStats([], DateTime(2026, 12, 22)).weeklyInsight,
        contains('first movement day'),
      );
    },
  );
  testWidgets(
    'completion replaces the start prompt and remains compact at 320px',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tz.initializeTimeZones();
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = AppStore(
        await SharedPreferences.getInstance(),
        FitnessApi(base: ''),
      );
      await store.start(const Profile(name: 'Guest'));
      await store.log(move('today', dayKey(store.now)));
      await tester.pumpWidget(RepTogetherApp(store: store, useFonts: false));
      await tester.pumpAndSettle();
      expect(find.text('Today complete'), findsOneWidget);
      expect(find.text('Start my 10-min move'), findsNothing);
      expect(find.text('Add another session'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );
  testWidgets(
    'crew mission requires all current members and does not claim solo completion',
    (tester) async {
      Future<void> show(List<Map<String, dynamic>> members) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: CrewMission(members: members)),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await show([
        {'name': 'One', 'credit': 1},
      ]);
      expect(find.text('You all showed up.'), findsNothing);
      await show([
        {'name': 'One', 'credit': 1},
        {'name': 'Two', 'credit': 0},
      ]);
      expect(find.text('You all showed up.'), findsNothing);
      await show([
        {'name': 'One', 'credit': 1},
        {'name': 'Two', 'credit': 1},
      ]);
      expect(find.text('You all showed up.'), findsOneWidget);
    },
  );
}
