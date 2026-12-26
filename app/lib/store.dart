import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'model.dart';
import 'package:timezone/timezone.dart' as tz;

class AppStore extends ChangeNotifier {
  final FitnessApi api;
  final SharedPreferences prefs;
  Profile? profile;
  List<Activity> activities = [];
  Map<String, dynamic> crew = {};
  List<Map<String, dynamic>> circles = [];
  bool circlesAvailable = false;
  bool busy = false;
  bool sessionUnavailable = false;
  String? error;
  AppStore(this.prefs, this.api);
  String get guestSpace => prefs.getString('rep_guest_space') ?? 'first';
  String get prefix =>
      (api.enabled ? 'rep_api_${api.base}_' : 'rep_local_') +
      (guestSpace == 'first' ? '' : 'second_');
  Future<void> switchGuestSpace() async {
    if (busy) return;
    await _save();
    final next = guestSpace == 'first' ? 'second' : 'first';
    await prefs.setString('rep_guest_space', next);
    profile = null;
    activities = [];
    crew = {};
    circles = [];
    api.token = null;
    error = null;
    sessionUnavailable = false;
    await init();
  }

  String get themeKey => prefs.getString('${prefix}theme') ?? 'lime';
  Future<void> setTheme(String key) async {
    await prefs.setString('${prefix}theme', key);
    notifyListeners();
  }

  bool get online => api.enabled;
  DateTime get now =>
      tz.TZDateTime.now(tz.getLocation(profile?.zone ?? 'Asia/Kolkata'));
  ProgressStats get stats => ProgressStats(activities, now);
  int get credit => min(stats.weeklyDays, profile?.goal ?? 3);
  Future<void> init() async {
    try {
      final raw = prefs.getString('${prefix}profile');
      if (raw != null) {
        profile = Profile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
      final logs = prefs.getString('${prefix}activities');
      if (logs != null) {
        activities = (jsonDecode(logs) as List)
            .map((a) => Activity.fromJson(Map<String, dynamic>.from(a as Map)))
            .toList();
      }
      api.token = prefs.getString('${prefix}token');
      if (online && api.token != null) await refresh();
      if (online && api.token == null) {
        profile = null;
        activities = [];
      }
    } catch (e) {
      error = e.toString();
    }
    notifyListeners();
  }

  Future<void> _save() async {
    if (profile != null) {
      await prefs.setString('${prefix}profile', jsonEncode(profile!.toJson()));
    }
    await prefs.setString(
      '${prefix}activities',
      jsonEncode(activities.map((a) => a.toJson()).toList()),
    );
  }

  Future<void> guard(Future<void> Function() action) async {
    if (busy) {
      throw const ApiFailure('Please wait for the current save to finish.');
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
    } catch (e) {
      if (e is ApiFailure && e.status == 401) sessionUnavailable = true;
      error = e.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> start(Profile p) => guard(() async {
    if (online) {
      final j = Map<String, dynamic>.from(
        await api.request('POST', '/guests', p.request()) as Map,
      );
      api.token = j['token'] as String;
      await prefs.setString('${prefix}token', api.token!);
    }
    profile = p;
    await _save();
  });
  Future<void> refresh() => guard(() async {
    if (!online || api.token == null) return;
    final result = await Future.wait([
      api.request('GET', '/me'),
      api.request('GET', '/activities'),
      api.request('GET', '/crew'),
    ]);
    profile = Profile.fromJson(Map<String, dynamic>.from(result[0] as Map));
    activities = (result[1] as List)
        .map((a) => Activity.fromJson(Map<String, dynamic>.from(a as Map)))
        .toList();
    crew = Map<String, dynamic>.from(result[2] as Map);
    await loadCircles();
    error = null;
    sessionUnavailable = false;
    await _save();
  });

  Future<void> updateProfile(Profile next) => guard(() async {
    if (next.name.trim().isEmpty ||
        next.name.length > 40 ||
        next.goal < 1 ||
        next.goal > 7 ||
        next.minutes < 1 ||
        next.minutes > 2147483647) {
      throw const ApiFailure('Check your name, movement days and time budget.');
    }
    tz.getLocation(next.zone);
    Profile saved = next;
    if (online) {
      saved = Profile.fromJson(
        Map<String, dynamic>.from(
          await api.request('PUT', '/me', next.request()) as Map,
        ),
      );
    }
    profile = saved;
    await _save();
    if (online) {
      try {
        crew = Map<String, dynamic>.from(
          await api.request('GET', '/crew') as Map,
        );
      } catch (_) {
        error =
            'Preferences saved. Refresh your crew to update the shared goal.';
      }
    }
  });

  Future<void> forgetUnavailableSession() => guard(() async {
    if (!online || !sessionUnavailable) return;
    await _clearLocal();
  });

  Future<void> setPhoto(String photo) => guard(() async {
    Profile next = profile!.withPhoto(photo);
    if (online) {
      next = Profile.fromJson(
        Map<String, dynamic>.from(
          await api.request('PUT', '/me/photo', {'photo': photo}) as Map,
        ),
      );
    }
    profile = next;
    await _save();
  });

  Future<void> log(Activity a) => guard(() async {
    Activity saved = a;
    if (online) {
      saved = Activity.fromJson(
        Map<String, dynamic>.from(
          await api.request('POST', '/activities', a.request()) as Map,
        ),
      );
    }
    if (!activities.any((x) => x.clientId == saved.clientId)) {
      activities.insert(0, saved);
    }
    await _save();
    if (online) {
      try {
        crew = Map<String, dynamic>.from(
          await api.request('GET', '/crew') as Map,
        );
      } catch (_) {
        error = 'Activity saved. Refresh the crew to update shared progress.';
      }
    }
  });
  Future<void> reflect(Activity a, String text) => guard(() async {
    if (online) {
      await api.request('PUT', '/activities/${a.id}/reflection', {
        'reflection': text,
      });
    }
    activities = activities
        .map((x) => x.id == a.id ? x.withReflection(text) : x)
        .toList();
    await _save();
  });
  Future<void> delete(Activity a) => guard(() async {
    if (online) await api.request('DELETE', '/activities/${a.id}');
    activities.removeWhere((x) => x.id == a.id);
    await _save();
    if (online) {
      try {
        crew = Map<String, dynamic>.from(
          await api.request('GET', '/crew') as Map,
        );
      } catch (_) {
        error = 'Removed. Refresh crew progress.';
      }
    }
  });
  Future<void> loadCircles() async {
    if (!online) return;
    try {
      circles = (await api.request('GET', '/circles') as List)
          .map((x) => Map<String, dynamic>.from(x as Map))
          .toList();
      circlesAvailable = true;
    } on ApiFailure catch (e) {
      if (e.status != 404) rethrow;
      circlesAvailable = false;
      circles = crew.isEmpty
          ? []
          : [
              {'id': crew['id'], 'name': crew['name']},
            ];
    }
  }

  Future<void> selectCircle(String id) => guard(() async {
    crew = Map<String, dynamic>.from(
      await api.request('PUT', '/crew/active', {'id': id}) as Map,
    );
  });
  Future<void> crewAction(String action, String value) => guard(() async {
    if (!online) {
      throw const ApiFailure(
        'Real crew sharing needs API mode. This is a local demo.',
      );
    }
    if (crew.isNotEmpty && !circlesAvailable) {
      throw const ApiFailure(
        'Update the server before adding another circle. Your existing circle is unchanged.',
      );
    }
    crew = Map<String, dynamic>.from(
      await api.request('POST', action == 'join' ? '/crew/join' : '/crew', {
            action == 'join' ? 'code' : 'name': value,
          })
          as Map,
    );
    await loadCircles();
  });
  Future<void> cheer(String id) => guard(() async {
    await api.request('POST', '/crew/cheers/$id');
    crew = Map<String, dynamic>.from(await api.request('GET', '/crew') as Map);
  });
  Future<void> leave({String? circle}) => guard(() async {
    await api.request(
      'DELETE',
      '/crew${circle == null ? '' : '?circle=$circle'}',
    );
    crew = Map<String, dynamic>.from(await api.request('GET', '/crew') as Map);
    await loadCircles();
  });
  Future<void> deleteCrew({String? circle}) => guard(() async {
    await api.request(
      'DELETE',
      '/crew/all${circle == null ? '' : '?circle=$circle'}',
    );
    crew = Map<String, dynamic>.from(await api.request('GET', '/crew') as Map);
    await loadCircles();
  });
  Future<void> reset() => guard(() async {
    if (online && api.token != null) await api.request('DELETE', '/me');
    await _clearLocal();
  });
  Future<void> _clearLocal() async {
    for (final key in [
      'profile',
      'activities',
      'token',
      'voice_move',
      'voice_rest',
    ]) {
      await prefs.remove('$prefix$key');
    }
    profile = null;
    activities = [];
    crew = {};
    circles = [];
    api.token = null;
    sessionUnavailable = false;
  }

  @override
  void dispose() {
    api.close();
    super.dispose();
  }
}
