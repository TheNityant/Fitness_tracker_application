import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:rep_together/api.dart';
import 'package:rep_together/model.dart';
import 'package:rep_together/store.dart';
import 'package:rep_together/ui.dart';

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
    expect(find.text('Look at you\nshowing up.'), findsOneWidget);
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
    await tester.tap(find.text('Crew'));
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
}
