import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:rep_together/api.dart';
import 'package:rep_together/model.dart';
import 'package:rep_together/store.dart';
import 'package:rep_together/ui.dart';
import 'package:rep_together/companion.dart';
import 'package:rep_together/voice.dart';

class FakeVoice extends VoiceSession {
  int started = 0, stopped = 0;
  @override
  bool get supported => true;
  @override
  Future<void> prepare() async {}
  @override
  Future<void> prepareMicrophone() async {}
  @override
  Future<void> start(
    Map<String, dynamic> config,
    void Function(Map<String, dynamic>) callback,
  ) async {
    started++;
  }

  // Deliberately no ended callback: this models Stop before a JS session exists.
  @override
  void stop() {
    stopped++;
  }
}

class VoiceApi extends FitnessApi {
  final bool fail;
  final Completer<dynamic>? gate;
  int tokenRequests = 0;
  VoiceApi({this.fail = false, this.gate})
    : super(base: 'https://example.invalid/api');
  @override
  Future<dynamic> request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    if (path.startsWith('/companion/live-session')) {
      tokenRequests++;
      if (fail) throw const ApiFailure('fixture failure', 502);
      return gate == null ? <String, dynamic>{} : await gate!.future;
    }
    return {
      'enabled': true,
      'available': true,
      'voiceAvailable': true,
      'provider': 'Gemini',
      'turns': [
        {'question': 'I walked', 'answer': 'How did it feel?'},
      ],
    };
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tz.initializeTimeZones();
  });
  Future<AppStore> open(
    WidgetTester tester,
    VoiceApi api,
    FakeVoice voice,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = AppStore(await SharedPreferences.getInstance(), api);
    store.profile = const Profile(name: 'Guest');
    await tester.pumpWidget(RepTogetherApp(store: store, useFonts: false));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(Home))).push(
      MaterialPageRoute<void>(
        builder: (_) => CompanionScreen(store: store, voice: voice),
      ),
    );
    await tester.pumpAndSettle();
    return store;
  }

  Future<void> start(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Start voice conversation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allow microphone'));
    await tester.pumpAndSettle();
  }

  testWidgets('failed token provisioning restores text and consent controls', (
    tester,
  ) async {
    final api = VoiceApi(fail: true), voice = FakeVoice();
    final store = await open(tester, api, voice);
    await start(tester);
    expect(api.tokenRequests, 1);
    expect(voice.started, 0);
    expect(find.text('End voice'), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
  testWidgets('End cancels pending provisioning and ignores the late token', (
    tester,
  ) async {
    final gate = Completer<dynamic>(),
        api = VoiceApi(gate: gate),
        voice = FakeVoice();
    final store = await open(tester, api, voice);
    await start(tester);
    expect(find.text('End voice'), findsOneWidget);
    await tester.tap(find.text('End voice'));
    await tester.pumpAndSettle();
    gate.complete(<String, dynamic>{});
    await tester.pumpAndSettle();
    expect(voice.started, 0);
    expect(find.text('End voice'), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
  testWidgets('clear and turn-off action lives only in the conversation menu', (
    tester,
  ) async {
    final store = await open(tester, VoiceApi(), FakeVoice());
    expect(find.text('Clear conversation & turn off AI'), findsNothing);
    await tester.tap(find.byTooltip('Conversation options'));
    await tester.pumpAndSettle();
    expect(find.text('Clear conversation & turn off AI'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
  testWidgets('active voice disables replacement Start and Read actions', (
    tester,
  ) async {
    final api = VoiceApi(), voice = FakeVoice();
    final store = await open(tester, api, voice);
    await start(tester);
    expect(voice.started, 1);
    expect(find.byTooltip('Start voice conversation'), findsNothing);
    final menu = tester.widget<PopupMenuButton<String>>(
      find.byWidgetPredicate(
        (w) =>
            w is PopupMenuButton<String> && w.tooltip == 'Conversation options',
      ),
    );
    expect(menu.enabled, isFalse);
    await tester.tap(find.text('End voice'));
    await tester.pumpAndSettle();
    expect(find.text('End voice'), findsNothing);
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
