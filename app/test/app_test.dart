import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:rep_together/api.dart';
import 'package:rep_together/model.dart';
import 'package:rep_together/store.dart';
import 'package:rep_together/ui.dart';
import 'package:rep_together/design.dart';
import 'package:rep_together/companion.dart';
import 'package:rep_together/crew_chat.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tz.initializeTimeZones();
  });
  Future<AppStore> store() async =>
      AppStore(await SharedPreferences.getInstance(), FitnessApi(base: ''));
  test(
    'local saves persist, duplicate retries count once, long reflections survive',
    () async {
      final s = await store();
      await s.start(const Profile(name: 'Nityant'));
      const log = Activity(
        id: 'a',
        clientId: 'same',
        kind: 'Walk',
        minutes: 10,
        date: '2026-12-24',
      );
      await s.log(log);
      await s.log(log);
      await s.reflect(log, 'x' * 10000);
      final reloaded = await store();
      await reloaded.init();
      expect(reloaded.activities.length, 1);
      expect(reloaded.activities.single.reflection.length, 10000);
      await reloaded.reset();
      expect(reloaded.profile, null);
      s.dispose();
      reloaded.dispose();
    },
  );
  testWidgets('desktop retains a phone-width frame', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await store();
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    expect(
      tester.getSize(find.byType(Scaffold).first).width,
      lessThanOrEqualTo(440),
    );
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
  testWidgets('mobile home and progress build without a provider or overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await store();
    await s.start(const Profile(name: 'Nityant'));
    final previousError = FlutterError.onError;
    FlutterError.onError = (details) {
      FlutterError.dumpErrorToConsole(details);
      previousError?.call(details);
    };
    addTearDown(() => FlutterError.onError = previousError);
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    await tester.pumpAndSettle();
    expect(tester.takeException(), null);
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('Your progress'), findsOneWidget);
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
  testWidgets('large custom duration totals fit Progress on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await store();
    await s.start(const Profile(name: 'Nityant'));
    for (var i = 0; i < 2; i++) {
      await s.log(
        Activity(
          id: 'large$i',
          clientId: 'large$i',
          kind: 'Walk',
          minutes: 2147483647,
          date: dayKey(s.now),
        ),
      );
    }
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('4294967294'), 200);
    expect(find.text('4294967294'), findsOneWidget);
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
  testWidgets('320px crew and long reflection editor remain usable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await store();
    await s.start(const Profile(name: 'Nityant'));
    const activity = Activity(
      id: 'long',
      clientId: 'long',
      kind: 'Walk',
      minutes: 10,
      date: '2026-12-24',
    );
    await s.log(activity);
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Circles'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), null);
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('+ Add a reflection'), 300);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('+ Add a reflection'));
    await tester.pumpAndSettle();
    expect(find.text('+ Add a reflection').hitTestable(), findsOneWidget);
    await tester.tap(find.text('+ Add a reflection'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'a' * 10000);
    await tester.ensureVisible(find.text('Save reflection'));
    await tester.tap(find.text('Save reflection'));
    await tester.pumpAndSettle();
    expect(s.activities.single.reflection.length, 10000);
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
  testWidgets('preferences can change without losing a completed move', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await store();
    await s.start(const Profile(name: 'Nityant'));
    await s.log(
      const Activity(
        id: 'saved',
        clientId: 'saved',
        kind: 'Walk',
        minutes: 10,
        date: '2026-12-24',
      ),
    );
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings and privacy'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Adjust my rhythm'));
    await tester.tap(find.text('Adjust my rhythm'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Updated name');
    await tester.tap(find.text('Mobility'));
    await tester.ensureVisible(find.byTooltip('Fewer movement days'));
    await tester.tap(find.byTooltip('Fewer movement days'));
    await tester.ensureVisible(find.text('Save my preferences'));
    await tester.tap(find.text('Save my preferences'));
    await tester.pumpAndSettle();
    expect(s.profile!.name, 'Updated name');
    expect(s.profile!.goal, 2);
    expect(s.profile!.kind, 'Mobility');
    expect(s.activities.length, 1);
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
  testWidgets('reduced-motion navigation and weekly recap fit at 320px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 850);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await store();
    await s.start(const Profile(name: 'Nityant'));
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Copy my weekly recap'), 250);
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
  testWidgets('today offers a start action before scrolling on a short phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await store();
    await s.start(const Profile(name: 'Nityant'));
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    await tester.pumpAndSettle();
    expect(find.text('Start my 10-min move').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Start my 10-min move'));
    await tester.pumpAndSettle();
    expect(find.byType(SessionScreen), findsOneWidget);
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });

  testWidgets('onboarding choices use lime and the badge clears the orbit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await store();
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    await tester.pumpAndSettle();
    final walk = tester.widget<ChoiceChip>(find.byType(ChoiceChip).first);
    expect(walk.selected, isTrue);
    expect(walk.selectedColor, lime);
    expect(walk.labelStyle!.color, ink);
    final orbit = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is OrbitPainter,
    );
    expect(
      tester.getRect(find.text('Every rep counts')).top,
      greaterThan(tester.getRect(orbit).bottom),
    );
    await tester.tap(find.text('Mobility'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ChoiceChip>(find.byType(ChoiceChip).at(1)).selected,
      isTrue,
    );
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });

  for (final viewport in [const Size(1280, 900), const Size(320, 568)]) {
    testWidgets('workout route and controls fit $viewport', (tester) async {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final s = await store();
      await s.start(const Profile(name: 'Nityant'));
      await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(Home))).push(
        MaterialPageRoute<void>(
          builder: (_) => SessionScreen(store: s, minutes: 10),
        ),
      );
      await tester.pumpAndSettle();
      final scaffold = find.descendant(
        of: find.byType(SessionScreen),
        matching: find.byType(Scaffold),
      );
      expect(tester.getSize(scaffold).width, lessThanOrEqualTo(440));
      final frame = tester.getRect(find.byKey(const ValueKey('phone-frame')));
      final action = find.text('Finish after one minute');
      expect(tester.getRect(action).bottom, lessThan(frame.bottom));
      expect(find.text('Pause for a moment').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Pause for a moment'));
      await tester.pumpAndSettle();
      expect(
        find.text('Resume when you’re ready').hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('End without saving'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(AlertDialog)).width,
        lessThanOrEqualTo(440),
      );
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(find.byType(SessionScreen), findsNothing);
      expect(s.activities, isEmpty);
      expect(tester.takeException(), null);
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    });
  }
  testWidgets('custom movement and duration persist through preferences', (
    tester,
  ) async {
    final s = await store();
    await s.start(const Profile(name: 'Nityant'));
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings and privacy'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Adjust my rhythm'));
    await tester.tap(find.text('Adjust my rhythm'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Custom movement'));
    await tester.tap(find.text('Custom movement'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Cycling');
    await tester.tap(find.text('Use this'));
    await tester.pumpAndSettle();
    expect(find.text('Cycling'), findsOneWidget);
    await tester.ensureVisible(find.text('Custom time'));
    await tester.tap(find.text('Custom time'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '240');
    await tester.tap(find.text('Use this'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save my preferences'));
    await tester.tap(find.text('Save my preferences'));
    await tester.pumpAndSettle();
    expect(s.profile!.kind, 'Cycling');
    expect(s.profile!.minutes, 240);
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
  test('guest spaces keep separate profiles and activity history', () async {
    final s = await store();
    await s.start(const Profile(name: 'First'));
    await s.log(
      const Activity(
        id: 'first',
        clientId: 'first',
        kind: 'Walk',
        minutes: 240,
        date: '2026-12-24',
      ),
    );
    await s.switchGuestSpace();
    expect(s.profile, isNull);
    expect(s.activities, isEmpty);
    await s.start(const Profile(name: 'Second', minutes: 120));
    await s.switchGuestSpace();
    expect(s.profile!.name, 'First');
    expect(s.activities.single.minutes, 240);
    s.dispose();
  });
  testWidgets(
    'companion is labelled AI and offline replies are not simulated',
    (tester) async {
      final s = await store();
      await s.start(const Profile(name: 'Nityant'));
      await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(Home))).push(
        MaterialPageRoute<void>(builder: (_) => CompanionScreen(store: s)),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No AI replies are simulated'),
        findsOneWidget,
      );
      expect(find.byTooltip('Send to AI companion'), findsNothing);
      expect(tester.takeException(), null);
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    },
  );
  testWidgets('companion composer remains usable above the phone keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final s = AppStore(
      await SharedPreferences.getInstance(),
      CompanionFakeApi(),
    );
    s.profile = const Profile(name: 'Guest');
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    await tester.pumpAndSettle();
    Navigator.of(
      tester.element(find.byType(Home)),
    ).push(MaterialPageRoute<void>(builder: (_) => CompanionScreen(store: s)));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 250);
    await tester.pumpAndSettle();
    expect(
      find.byTooltip('Send to AI companion').hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
  testWidgets('theme changes update actual controls and survive reload', (
    tester,
  ) async {
    final s = await store();
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    await tester.pumpAndSettle();
    await s.setTheme('pink');
    await tester.pumpAndSettle();
    expect(
      tester.widget<ChoiceChip>(find.byType(ChoiceChip).first).selectedColor,
      themeAccents['pink'],
    );
    final reloaded = await store();
    expect(reloaded.themeKey, 'pink');
    for (final color in themeAccents.values) {
      expect(
        (color.computeLuminance() + .05) / (ink.computeLuminance() + .05),
        greaterThanOrEqualTo(4.5),
      );
    }
    await tester.pumpWidget(const SizedBox());
    s.dispose();
    reloaded.dispose();
  });
  testWidgets('reviewing another day cannot start a workout', (tester) async {
    final s = await store();
    await s.start(const Profile(name: 'Guest'));
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    await tester.pumpAndSettle();
    final first = monday(s.now);
    final other = dayKey(first) == dayKey(s.now)
        ? first.add(const Duration(days: 1))
        : first;
    await tester.ensureVisible(find.byKey(ValueKey('day-${dayKey(other)}')));
    await tester.tap(find.byKey(ValueKey('day-${dayKey(other)}')));
    await tester.pumpAndSettle();
    expect(find.text('Start my 10-min move'), findsNothing);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.textContaining('Return to today'), findsOneWidget);
    await tester.ensureVisible(find.byKey(ValueKey('day-${dayKey(s.now)}')));
    await tester.tap(find.byKey(ValueKey('day-${dayKey(s.now)}')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.text('Start my 10-min move'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
  testWidgets(
    'crew composer sends without keyboard overflow on a narrow phone',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final s = AppStore(await SharedPreferences.getInstance(), CrewFakeApi());
      s.profile = const Profile(name: 'Guest');
      await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
      await tester.pumpAndSettle();
      Navigator.of(
        tester.element(find.byType(Home)),
      ).push(MaterialPageRoute<void>(builder: (_) => CrewChat(store: s)));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Walk at 6?');
      await tester.pump(const Duration(seconds: 5));
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Walk at 6?',
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      expect(find.text('Walk at 6?'), findsOneWidget);
      expect(tester.takeException(), null);
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    },
  );
  testWidgets('both AI companions are discoverable in Crew', (tester) async {
    final s = await store();
    await s.start(const Profile(name: 'Guest'));
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Circles'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Sage (AI)'), 200);
    expect(find.text('Milo (AI)'), findsOneWidget);
    expect(find.text('Sage (AI)'), findsOneWidget);
    await tester.ensureVisible(find.text('Sage (AI)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sage (AI)'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<CompanionScreen>(find.byType(CompanionScreen)).persona,
      'rest',
    );
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
  testWidgets('enlarged text fits Today and Progress on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final s = await store();
    await s.start(const Profile(name: 'Guest'));
    await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
    await tester.pumpAndSettle();
    expect(tester.takeException(), null);
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
  testWidgets(
    'settings theme choice updates selection while the sheet stays open',
    (tester) async {
      final s = await store();
      await s.start(const Profile(name: 'Guest'));
      await tester.pumpWidget(RepTogetherApp(store: s, useFonts: false));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings and privacy'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Pink'));
      await tester.tap(find.text('Pink'));
      await tester.pumpAndSettle();
      final chip = tester.widget<ChoiceChip>(
        find.ancestor(of: find.text('Pink'), matching: find.byType(ChoiceChip)),
      );
      expect(chip.selected, isTrue);
      expect(chip.selectedColor, themeAccents['pink']);
      expect(
        Theme.of(tester.element(find.text('Pink'))).colorScheme.primary,
        themeAccents['pink'],
      );
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    },
  );
}

class CompanionFakeApi extends FitnessApi {
  CompanionFakeApi() : super(base: 'https://example.invalid/api');
  @override
  Future<dynamic> request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async => {'enabled': true, 'available': true, 'turns': []};
}

class CrewFakeApi extends FitnessApi {
  CrewFakeApi() : super(base: 'https://example.invalid/api');
  final List<Map<String, dynamic>> rows = [];
  int reads = 0;
  @override
  Future<dynamic> request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    if (path.startsWith('/crew?')) {
      return <String, dynamic>{'name': 'Friends', 'id': 'fixture-circle'};
    }
    if (method == 'GET' && reads++ > 0) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    if (method == 'POST') {
      rows.add({
        'id': body!['id'],
        'body': body['text'],
        'name': 'Guest',
        'mine': true,
      });
    }
    return rows;
  }
}
