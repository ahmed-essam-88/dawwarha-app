import 'package:flutter_test/flutter_test.dart';

import 'package:environmental_challenges/models/progress.dart';

void main() {
  final day1 = DateTime(2026, 12, 20, 10);

  test('a confirmed scan is worth 5 and the sixth of the day still counts, the seventh does not', () {
    var s = ProgressState.empty();
    for (var i = 0; i < 6; i++) {
      final (next, awarded) = s.award(ProgressAction.scanConfirmed, day1);
      expect(awarded, 5, reason: 'scan ${i + 1} of the day');
      s = next;
    }
    final (after, awarded) = s.award(ProgressAction.scanConfirmed, day1);
    expect(awarded, 0, reason: 'the daily cap is 6');
    expect(after.points, 30);
  });

  test('the daily cap resets on the next day', () {
    var s = ProgressState.empty();
    for (var i = 0; i < 6; i++) {
      s = s.award(ProgressAction.scanConfirmed, day1).$1;
    }
    final (next, awarded) = s.award(ProgressAction.scanConfirmed, DateTime(2026, 12, 21, 9));
    expect(awarded, 5);
    expect(next.counter('scanConfirmed'), 7);
  });

  test('a streak grows on consecutive days and keeps the points when it breaks', () {
    var s = ProgressState.empty();
    s = s.award(ProgressAction.scanConfirmed, DateTime(2026, 12, 20, 10)).$1;
    expect(s.streak, 1);
    s = s.award(ProgressAction.scanConfirmed, DateTime(2026, 12, 21, 10)).$1;
    expect(s.streak, 2);
    s = s.award(ProgressAction.scanConfirmed, DateTime(2026, 12, 22, 10)).$1;
    expect(s.streak, 3);
    // two days missed, and no grace day has been earned yet
    s = s.award(ProgressAction.scanConfirmed, DateTime(2026, 12, 25, 10)).$1;
    expect(s.streak, 1, reason: 'the streak starts again, the points stay');
    expect(s.points, 20);
  });

  test('seven days in a row banks a grace day, and a missed day spends it instead of resetting', () {
    var s = ProgressState.empty();
    for (var d = 20; d <= 26; d++) {
      s = s.award(ProgressAction.scanConfirmed, DateTime(2026, 12, d, 10)).$1;
    }
    expect(s.streak, 7);
    expect(s.freezes, 1);
    // 27th missed, action on the 28th: the grace day covers it
    final (next, _) = s.award(ProgressAction.scanConfirmed, DateTime(2026, 12, 28, 10));
    expect(next.streak, 8);
    expect(next.freezes, 0);
  });

  test('a grace day is spent at most once a week', () {
    var s = ProgressState.empty();
    for (var d = 20; d <= 26; d++) {
      s = s.award(ProgressAction.scanConfirmed, DateTime(2026, 12, d, 10)).$1;
    }
    s = s.award(ProgressAction.scanConfirmed, DateTime(2026, 12, 28, 10)).$1; // spends the freeze
    final (next, _) = s.award(ProgressAction.scanConfirmed, DateTime(2026, 12, 31, 10)); // another gap, same week
    expect(next.streak, 1);
  });

  test('a lesson pays once, ever', () {
    var s = ProgressState.empty();
    final (a, first) = s.award(ProgressAction.lesson, day1, id: 'glass');
    expect(first, 10);
    s = a;
    final (b, second) = s.award(ProgressAction.lesson, DateTime(2027, 1, 5), id: 'glass');
    expect(second, 0);
    expect(b.points, 10);
    final (c, other) = b.award(ProgressAction.lesson, DateTime(2027, 1, 5), id: 'paper');
    expect(other, 10);
    expect(c.lessons, {'glass', 'paper'});
  });

  test('a pickup request pays once a week, a centre report twice', () {
    var s = ProgressState.empty();
    final monday = DateTime(2026, 12, 21, 10);
    final (a, first) = s.award(ProgressAction.pickupSent, monday);
    expect(first, 50);
    s = a;
    expect(s.award(ProgressAction.pickupSent, DateTime(2026, 12, 22, 9)).$2, 0, reason: 'same week');
    expect(s.award(ProgressAction.pickupSent, DateTime(2026, 12, 28, 9)).$2, 50, reason: 'a new week');

    var r = ProgressState.empty();
    r = r.award(ProgressAction.centreReport, day1).$1;
    r = r.award(ProgressAction.centreReport, day1).$1;
    expect(r.award(ProgressAction.centreReport, day1).$2, 0);
  });

  test('levels follow the lifetime points', () {
    var s = ProgressState.empty();
    expect(s.level.en, 'Beginner');
    s = s.award(ProgressAction.pickupSent, day1).$1; // 50
    for (var i = 0; i < 6; i++) {
      s = s.award(ProgressAction.scanConfirmed, DateTime(2026, 12, 20 + 1, 10)).$1;
    }
    expect(s.points, 80);
    expect(s.level.en, 'Beginner');
    final later = ProgressState.empty().award(ProgressAction.pickupSent, day1).$1;
    expect(later.pointsToNextLevel, 150);
  });

  test('badges are earned from what actually happened', () {
    var s = ProgressState.empty();
    expect(s.badges, isEmpty);
    s = s.award(ProgressAction.scanConfirmed, day1).$1;
    expect(s.badges, contains('first_scan'));
    for (var i = 0; i < 10; i++) {
      s = s.useMoneyCalculator(day1).$1;
    }
    expect(s.badges, contains('scale_awake'));
    s = s.setFlag('bag10');
    expect(s.badges, contains('full_bag'));
  });

  test('a perfect win counts only when it is perfect', () {
    var s = ProgressState.empty();
    s = s.award(ProgressAction.gameWin, day1, perfect: false).$1;
    expect(s.perfectGames, 0);
    s = s.award(ProgressAction.gameWin, day1, perfect: true).$1;
    expect(s.perfectGames, 1);
  });

  test('state survives a round trip through json', () {
    var s = ProgressState.empty();
    s = s.award(ProgressAction.scanConfirmed, day1).$1;
    s = s.setFlag('contacted');
    final back = ProgressState.fromJson(s.toJson());
    expect(back.points, s.points);
    expect(back.streak, s.streak);
    expect(back.badges, s.badges);
    expect(back.flags, s.flags);
    expect(back.lastDay, s.lastDay);
  });
}
