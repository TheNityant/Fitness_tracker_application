import 'package:flutter_test/flutter_test.dart';
import 'package:rep_together/model.dart';

Activity a(String id, String date) =>
    Activity(id: id, clientId: id, kind: 'Walk', minutes: 10, date: date);
void main() {
  test(
    'recap uses this week only, badges use real history, reflections stay private',
    () {
      final history = [
        const Activity(
          id: 'old',
          clientId: 'old',
          kind: 'Walk',
          minutes: 40,
          date: '2026-12-20',
          reflection: 'PRIVATE_NOTE',
        ),
        a('monday', '2026-12-21'),
        a('today', '2026-12-24'),
        a('duplicate_day', '2026-12-24'),
      ];
      final s = ProgressStats(history, DateTime(2026, 12, 24));
      expect(s.weeklyMinutes, 30);
      expect(s.weeklyDays, 2);
      expect(s.milestones.where((m) => m.earned).length, 3);
      final recap = s.recap(const Profile(name: 'Someone', goal: 3));
      expect(recap, contains('2 movement days'));
      expect(recap, contains('30 minutes'));
      expect(recap, isNot(contains('PRIVATE_NOTE')));
      expect(recap, isNot(contains('Someone')));
      expect(
        ProgressStats(
          [],
          DateTime(2026, 12, 24),
        ).milestones.any((m) => m.earned),
        false,
      );
    },
  );
  test('yesterday remains an active streak before today is complete', () {
    final s = ProgressStats([
      a('1', '2026-12-22'),
      a('2', '2026-12-23'),
    ], DateTime(2026, 12, 24));
    expect(s.currentStreak, 2);
    expect(s.bestStreak, 2);
    expect(s.weeklyDays, 2);
  });
  test('same day is one credit; a gap resets current streak', () {
    final s = ProgressStats([
      a('1', '2026-12-20'),
      a('2', '2026-12-24'),
      a('3', '2026-12-24'),
    ], DateTime(2026, 12, 24));
    expect(s.weeklyDays, 1);
    expect(s.currentStreak, 1);
    expect(s.dates.length, 2);
    expect(s.minutes, 30);
  });
  test('empty history has no invented best streak', () {
    final s = ProgressStats([], DateTime(2026, 12, 24));
    expect(s.bestStreak, 0);
    expect(s.currentStreak, 0);
    expect(s.needsComeback, false);
  });
  test('week boundary and comeback preserve historical achievements', () {
    final s = ProgressStats([
      a('1', '2026-12-19'),
      a('2', '2026-12-20'),
    ], DateTime(2026, 12, 24));
    expect(s.weeklyDays, 0);
    expect(s.needsComeback, true);
    expect(s.bestStreak, 2);
  });
}
