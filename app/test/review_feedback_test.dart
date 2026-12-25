import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:rep_together/api.dart';
import 'package:rep_together/model.dart';
import 'package:rep_together/store.dart';
import 'package:rep_together/ui.dart';
import 'package:rep_together/design.dart';
import 'package:rep_together/conversation_design.dart';
import 'package:rep_together/profile_editor.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tz.initializeTimeZones();
  });
  Future<AppStore> store() async {
    final s = AppStore(
      await SharedPreferences.getInstance(),
      FitnessApi(base: ''),
    );
    await s.start(
      const Profile(name: 'Guest', kind: 'Weight lifting', minutes: 60),
    );
    return s;
  }

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets(
    'wrapped choice rows keep a visible gap in onboarding and preferences',
    (tester) async {
      phone(tester);
      final s = AppStore(
        await SharedPreferences.getInstance(),
        FitnessApi(base: ''),
      );
      await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
      await tester.pumpAndSettle();
      final onboardingWraps = tester.widgetList<Wrap>(find.byType(Wrap));
      expect(
        onboardingWraps
            .where((w) => w.children.any((c) => c is CustomRhythm))
            .every((w) => w.runSpacing >= 12),
        isTrue,
      );
      await s.start(const Profile(name: 'Guest'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings and privacy'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Adjust my rhythm'));
      await tester.tap(find.text('Adjust my rhythm'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Custom movement'));
      final preset = tester.getRect(
        find.ancestor(of: find.text('Walk'), matching: find.byType(ChoiceChip)),
      );
      final custom = tester.getRect(
        find.ancestor(
          of: find.text('Custom movement'),
          matching: find.byType(ChoiceChip),
        ),
      );
      expect(custom.top - preset.bottom, greaterThanOrEqualTo(12));
      expect(tester.takeException(), null);
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    },
  );
  testWidgets(
    'settings and preference forms have a reachable back action without saving',
    (tester) async {
      phone(tester);
      final s = await store();
      await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings and privacy'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back to app'));
      await tester.pumpAndSettle();
      expect(find.text('Your space.'), findsNothing);
      await tester.tap(find.byTooltip('Settings and privacy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Adjust my rhythm'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Unsaved name');
      await tester.tap(find.byTooltip('Back to app'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileEditor), findsNothing);
      expect(s.profile!.name, 'Guest');
      expect(find.text('Today').hitTestable(), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    },
  );
  testWidgets(
    'identical manual logs require explicit separate-session confirmation',
    (tester) async {
      phone(tester);
      final s = await store();
      await s.log(
        Activity(
          id: 'first',
          clientId: 'first',
          kind: 'Weight lifting',
          minutes: 60,
          date: dayKey(s.now),
        ),
      );
      await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Already moved? Log it here'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Already moved? Log it here'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save my move'));
      await tester.tap(find.text('Save my move'));
      await tester.pumpAndSettle();
      expect(find.text('Log a separate session?'), findsOneWidget);
      await tester.tap(find.text('Go back'));
      await tester.pumpAndSettle();
      expect(s.activities.length, 1);
      await tester.tap(find.text('Save my move'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add separate session'));
      await tester.pumpAndSettle();
      expect(s.activities.length, 2);
      expect(s.stats.minutes, 120);
      expect(s.credit, 1);
      expect(tester.takeException(), null);
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    },
  );
  testWidgets(
    'sent and received chat bubbles are distinct and fit narrow enlarged text',
    (tester) async {
      phone(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ConversationBackdrop(
              motif: 'crew',
              child: ListView(
                children: const [
                  MessageBubble(
                    name: 'You',
                    text: 'I can go for a short walk today.',
                    mine: true,
                  ),
                  MessageBubble(
                    name: 'Friend',
                    text: 'Meet you outside after class.',
                    mine: false,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final mine = tester.getRect(find.byType(MessageBubble).first);
      final sent = tester.getRect(
        find
            .ancestor(
              of: find.text('I can go for a short walk today.'),
              matching: find.byType(Container),
            )
            .first,
      );
      final received = tester.getRect(
        find
            .ancestor(
              of: find.text('Meet you outside after class.'),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(sent.right, closeTo(mine.right, 1));
      expect(received.left, lessThan(sent.left));
      expect(tester.takeException(), null);
    },
  );
  test(
    'profile photo cache survives reload and is excluded from preference request payloads',
    () async {
      final s = await store();
      await s.setPhoto('data:image/jpeg;base64,fixture');
      final copy = AppStore(
        await SharedPreferences.getInstance(),
        FitnessApi(base: ''),
      );
      await copy.init();
      expect(copy.profile!.photo, s.profile!.photo);
      expect(copy.profile!.request().containsKey('photo'), isFalse);
      await copy.setPhoto('');
      expect(copy.profile!.photo, isEmpty);
      s.dispose();
      copy.dispose();
    },
  );
}
