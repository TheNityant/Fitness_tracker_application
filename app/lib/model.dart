import 'dart:math';

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime monday(DateTime now) {
  final d = DateTime(now.year, now.month, now.day);
  return DateTime(d.year, d.month, d.day - d.weekday + 1);
}

String newId() {
  final r = Random.secure();
  return List.generate(
    24,
    (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

class Profile {
  final String name, kind, zone, photo;
  final int goal, minutes;
  const Profile({
    required this.name,
    this.kind = 'Walk',
    this.goal = 3,
    this.minutes = 10,
    this.zone = 'Asia/Kolkata',
    this.photo = '',
  });
  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    name: j['name'] as String,
    kind: j['kind'] as String,
    goal: (j['goal'] as num).toInt(),
    minutes: (j['minutes'] as num).toInt(),
    zone: j['zone'] as String,
    photo: j['photo'] as String? ?? '',
  );
  Map<String, dynamic> toJson() => {...request(), 'photo': photo};
  Profile withPhoto(String value) => Profile(
    name: name,
    kind: kind,
    zone: zone,
    goal: goal,
    minutes: minutes,
    photo: value,
  );
  Map<String, dynamic> request() => {
    'name': name,
    'kind': kind,
    'goal': goal,
    'minutes': minutes,
    'zone': zone,
  };
}

class Activity {
  final String id, clientId, kind, date, reflection, source;
  final int minutes;
  const Activity({
    required this.id,
    required this.clientId,
    required this.kind,
    required this.minutes,
    required this.date,
    this.reflection = '',
    this.source = 'manual',
  });
  factory Activity.fromJson(Map<String, dynamic> j) => Activity(
    id: j['id'] as String,
    clientId: (j['clientId'] ?? j['client_id']) as String,
    kind: j['kind'] as String,
    minutes: (j['minutes'] as num).toInt(),
    date: (j['localDate'] ?? j['local_date']) as String,
    reflection: j['reflection'] as String? ?? '',
    source: j['source'] as String? ?? 'manual',
  );
  Map<String, dynamic> toJson() => {'id': id, ...request()};
  Map<String, dynamic> request() => {
    'clientId': clientId,
    'kind': kind,
    'minutes': minutes,
    'localDate': date,
    'reflection': reflection,
    'source': source,
  };
  Activity withReflection(String text) => Activity(
    id: id,
    clientId: clientId,
    kind: kind,
    minutes: minutes,
    date: date,
    reflection: text,
    source: source,
  );
}

class ProgressStats {
  final List<Activity> activities;
  final DateTime now;
  ProgressStats(this.activities, this.now);
  Set<String> get dates => activities.map((a) => a.date).toSet();
  List<Activity> get weeklyActivities => activities
      .where(
        (a) =>
            a.date.compareTo(dayKey(monday(now))) >= 0 &&
            a.date.compareTo(dayKey(now)) <= 0,
      )
      .toList();
  int get weeklyMinutes =>
      weeklyActivities.fold(0, (sum, a) => sum + a.minutes);
  int get previousWeekDays {
    final start = monday(now);
    final previous = DateTime(start.year, start.month, start.day - 7);
    // Compare equal portions of the week, rather than Friday against all seven days.
    final end = DateTime(
      previous.year,
      previous.month,
      previous.day + now.weekday - 1,
    );
    return dates
        .where(
          (d) =>
              d.compareTo(dayKey(previous)) >= 0 &&
              d.compareTo(dayKey(end)) <= 0,
        )
        .length;
  }

  String get weeklyInsight {
    if (activities.isEmpty) return 'Your first movement day starts here.';
    if (weeklyDays == 0) return 'A new week, with your earlier progress kept.';
    final delta = weeklyDays - previousWeekDays;
    if (previousWeekDays == 0) {
      return '$weeklyDays movement day${weeklyDays == 1 ? '' : 's'} this week. A start worth keeping.';
    }
    if (delta > 0) {
      return '$delta more movement day${delta == 1 ? '' : 's'} than this point last week.';
    }
    if (delta == 0) {
      return 'You are matching your rhythm from this point last week.';
    }
    return '$weeklyDays movement day${weeklyDays == 1 ? '' : 's'} this week. There is room to go at your pace.';
  }

  String get nextMilestone {
    if (activities.isEmpty) return 'Log one activity to mark your first move.';
    if (dates.length < 3) {
      return '${3 - dates.length} more movement day${3 - dates.length == 1 ? '' : 's'} to Finding your rhythm.';
    }
    if (minutes < 60) {
      return '${60 - minutes} more minutes to An hour for yourself.';
    }
    if (dates.length < 7) {
      return '${7 - dates.length} more movement day${7 - dates.length == 1 ? '' : 's'} to Seven small beginnings.';
    }
    return 'Every milestone earned. Keep a rhythm that works for you.';
  }

  String recap(Profile profile) =>
      'My little moves · week of ${dayKey(monday(now))}\n'
      '$weeklyDays movement day${weeklyDays == 1 ? '' : 's'} · $weeklyMinutes minutes for me\n'
      'My weekly goal: ${profile.goal} movement days\n'
      'Every rep moves me forward. #RepTogether';
  List<Milestone> get milestones => [
    Milestone(
      'first',
      'The first little move',
      'Log your first activity',
      activities.isNotEmpty,
    ),
    Milestone(
      'three',
      'Finding your rhythm',
      'Move on 3 different days',
      dates.length >= 3,
    ),
    Milestone(
      'hour',
      'An hour for yourself',
      'Collect 60 movement minutes',
      minutes >= 60,
    ),
    Milestone(
      'seven',
      'Seven small beginnings',
      'Move on 7 different days',
      dates.length >= 7,
    ),
  ];
  int get minutes => activities.fold(0, (s, a) => s + a.minutes);
  int get weeklyDays => dates
      .where(
        (d) =>
            d.compareTo(dayKey(monday(now))) >= 0 &&
            d.compareTo(dayKey(now)) <= 0,
      )
      .length;
  int get currentStreak {
    var d = DateTime(now.year, now.month, now.day);
    if (!dates.contains(dayKey(d))) d = DateTime(d.year, d.month, d.day - 1);
    var count = 0;
    while (dates.contains(dayKey(d))) {
      count++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return count;
  }

  int get bestStreak {
    final days = dates.toList()..sort();
    var best = 0, run = 0;
    DateTime? previous;
    for (final key in days) {
      final d = DateTime.parse(key);
      run =
          previous != null &&
              dayKey(
                    DateTime(previous.year, previous.month, previous.day + 1),
                  ) ==
                  key
          ? run + 1
          : 1;
      if (run > best) best = run;
      previous = d;
    }
    return best;
  }

  bool get needsComeback {
    if (activities.isEmpty) return false;
    final last = dates.toList()..sort();
    return DateTime(
          now.year,
          now.month,
          now.day,
        ).difference(DateTime.parse(last.last)).inDays >=
        3;
  }
}

class Milestone {
  final String id, title, description;
  final bool earned;
  const Milestone(this.id, this.title, this.description, this.earned);
}

String zoneLabel(String value) =>
    value.replaceAll('_', ' ').replaceAll('/', ' / ');
