import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:rep_together/api.dart';
import 'package:rep_together/model.dart';
import 'package:rep_together/store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tz.initializeTimeZones();
  });
  test('preferences persist without removing history', () async {
    final prefs = await SharedPreferences.getInstance();
    final s = AppStore(prefs, FitnessApi(base: ''));
    await s.start(const Profile(name: 'Before'));
    await s.log(
      const Activity(
        id: 'a',
        clientId: 'a',
        kind: 'Walk',
        minutes: 10,
        date: '2026-12-24',
        reflection: 'Keep me',
      ),
    );
    await s.updateProfile(
      const Profile(
        name: 'After',
        kind: 'Mobility',
        minutes: 5,
        goal: 2,
        zone: 'UTC',
      ),
    );
    final loaded = AppStore(prefs, FitnessApi(base: ''));
    await loaded.init();
    expect(loaded.profile!.name, 'After');
    expect(loaded.profile!.goal, 2);
    expect(loaded.activities.single.reflection, 'Keep me');
    s.dispose();
    loaded.dispose();
  });
  test('failed refresh commits no partial profile/history update', () async {
    final api = FitnessApi(
      base: 'https://example.test/api',
      client: MockClient((r) async {
        if (r.url.path.endsWith('/me')) {
          return http.Response(
            jsonEncode(const Profile(name: 'Changed on server').toJson()),
            200,
          );
        }
        return http.Response('{"message":"Try later"}', 503);
      }),
    );
    api.token = 'guest';
    final s = AppStore(await SharedPreferences.getInstance(), api);
    s.profile = const Profile(name: 'Cached');
    s.activities = [
      const Activity(
        id: 'cached',
        clientId: 'cached',
        kind: 'Walk',
        minutes: 10,
        date: '2026-12-24',
      ),
    ];
    await expectLater(s.refresh(), throwsA(isA<ApiFailure>()));
    expect(s.profile!.name, 'Cached');
    expect(s.activities.single.id, 'cached');
    expect(s.busy, false);
    expect(s.error, contains('Try later'));
    s.dispose();
  });
  test(
    'an unavailable session preserves cached history until explicitly replaced',
    () async {
      final requests = <String>[];
      final api = FitnessApi(
        base: 'https://example.test/api',
        client: MockClient((r) async {
          requests.add(r.method);
          return http.Response('{"message":"Unknown guest"}', 401);
        }),
      );
      final prefs = await SharedPreferences.getInstance();
      final s = AppStore(prefs, api);
      await prefs.setString('${s.prefix}token', 'old');
      await prefs.setString(
        '${s.prefix}profile',
        jsonEncode(const Profile(name: 'Cached').toJson()),
      );
      await prefs.setString(
        '${s.prefix}activities',
        jsonEncode([
          const Activity(
            id: 'old',
            clientId: 'old',
            kind: 'Walk',
            minutes: 10,
            date: '2026-12-24',
          ).toJson(),
        ]),
      );
      await s.init();
      expect(s.sessionUnavailable, true);
      expect(s.activities.length, 1);
      await s.forgetUnavailableSession();
      expect(s.profile, null);
      expect(s.activities, isEmpty);
      expect(requests, isNot(contains('DELETE')));
      s.dispose();
    },
  );
}
