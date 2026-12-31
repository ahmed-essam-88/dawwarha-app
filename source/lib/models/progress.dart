/// Points, levels, badges and the daily streak.
///
/// Everything here is pure: the same inputs always give the same state, so the
/// rules can be tested without a phone. The numbers are the economy the app
/// tells the user about, so they live in one place and nowhere else.
library;

enum ProgressAction {
  scanConfirmed, // a scan the user kept as right
  correction, // the user corrected the scanner's guess
  lesson, // finished one education page, once per page
  gameWin, // won a game level
  gameReplay, // replayed a level already won
  dailyChallenge, // finished today's challenge
  pickupSent, // sent a pickup request
  pickupDone, // marked a pickup as done
  centreReport, // reported or suggested a place
}

class ActionRule {
  final int points;
  final int? perDay;
  final int? perWeek;
  const ActionRule(this.points, {this.perDay, this.perWeek});
}

const actionRules = <ProgressAction, ActionRule>{
  ProgressAction.scanConfirmed: ActionRule(5, perDay: 6),
  ProgressAction.correction: ActionRule(3, perDay: 5),
  ProgressAction.lesson: ActionRule(10), // once per lesson, tracked by id
  ProgressAction.gameWin: ActionRule(15, perDay: 3),
  ProgressAction.gameReplay: ActionRule(2, perDay: 3),
  ProgressAction.dailyChallenge: ActionRule(20, perDay: 1),
  ProgressAction.pickupSent: ActionRule(50, perWeek: 1),
  ProgressAction.pickupDone: ActionRule(30, perDay: 1),
  ProgressAction.centreReport: ActionRule(25, perWeek: 2),
};

class ProgressLevel {
  final int at;
  final String ar, en;
  const ProgressLevel(this.at, this.ar, this.en);
}

const progressLevels = <ProgressLevel>[
  ProgressLevel(0, 'مبتدئ', 'Beginner'),
  ProgressLevel(200, 'بيفرز', 'Sorter'),
  ProgressLevel(600, 'ثابت', 'Steady'),
  ProgressLevel(1500, 'محترف فرز', 'Pro sorter'),
  ProgressLevel(3500, 'مرجع الحتة', 'Area reference'),
];

class ProgressBadge {
  final String id, ar, en;
  final bool Function(ProgressState s) earned;
  const ProgressBadge(this.id, this.ar, this.en, this.earned);
}

class ProgressState {
  final int points;
  final int streak;
  final String lastDay; // yyyy-mm-dd of the last day with a real action
  final int freezes; // banked «يوم سماح»
  final String freezeWeek; // week in which a freeze was last used
  final Map<String, int> counters; // lifetime counters: scans, corrections, ...
  final Map<String, int> dayCounts; // action name -> count on dayKey
  final String dayKey;
  final Map<String, int> weekCounts; // action name -> count in weekKey
  final String weekKey;
  final Set<String> badges;
  final Set<String> lessons; // lesson ids already paid for
  final Set<String> flags; // bag10, contacted, ...
  final int moneyCalcUses;
  final int perfectGames;
  final int spent;

  const ProgressState({
    this.points = 0,
    this.streak = 0,
    this.lastDay = '',
    this.freezes = 0,
    this.freezeWeek = '',
    this.counters = const {},
    this.dayCounts = const {},
    this.dayKey = '',
    this.weekCounts = const {},
    this.weekKey = '',
    this.badges = const {},
    this.lessons = const {},
    this.flags = const {},
    this.moneyCalcUses = 0,
    this.perfectGames = 0,
    this.spent = 0,
  });

  factory ProgressState.empty() => const ProgressState();

  static String dayOf(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  /// Monday of the week containing [t], so a week is stable regardless of locale.
  static String weekOf(DateTime t) => dayOf(DateTime(t.year, t.month, t.day).subtract(Duration(days: t.weekday - 1)));

  int counter(String name) => counters[name] ?? 0;
  bool hasFlag(String f) => flags.contains(f);

  /// Points earned over the lifetime of the install, before any were spent on a reward.
  /// The level is worked out from this, so redeeming a reward never takes a level away.
  int get earned => points + spent;

  ProgressLevel get level {
    var current = progressLevels.first;
    for (final l in progressLevels) {
      if (earned >= l.at) current = l;
    }
    return current;
  }

  ProgressLevel? get nextLevel {
    for (final l in progressLevels) {
      if (earned < l.at) return l;
    }
    return null;
  }

  /// What the user has to do for the next level, 0 when the last level is reached.
  int get pointsToNextLevel => nextLevel == null ? 0 : nextLevel!.at - earned;

  /// Points left over in the current level, for the level progress bar.
  int get pointsIntoLevel => earned - level.at;

  /// Takes [cost] points for a reward. Returns null when the balance cannot pay for it.
  ProgressState? spend(int cost) {
    if (cost <= 0 || points < cost) return null;
    return _copy(points: points - cost, spent: spent + cost);
  }

  Map<String, dynamic> toJson() => {
        'points': points,
        'streak': streak,
        'lastDay': lastDay,
        'freezes': freezes,
        'freezeWeek': freezeWeek,
        'counters': counters,
        'dayCounts': dayCounts,
        'dayKey': dayKey,
        'weekCounts': weekCounts,
        'weekKey': weekKey,
        'badges': badges.toList(),
        'lessons': lessons.toList(),
        'flags': flags.toList(),
        'moneyCalcUses': moneyCalcUses,
        'perfectGames': perfectGames,
        'spent': spent,
      };

  factory ProgressState.fromJson(Map<String, dynamic> j) {
    Map<String, int> ints(dynamic v) => (v is Map) ? v.map((k, x) => MapEntry('$k', (x as num).toInt())) : <String, int>{};
    Set<String> strs(dynamic v) => (v is List) ? v.map((e) => '$e').toSet() : <String>{};
    return ProgressState(
      points: (j['points'] as num?)?.toInt() ?? 0,
      streak: (j['streak'] as num?)?.toInt() ?? 0,
      lastDay: (j['lastDay'] as String?) ?? '',
      freezes: (j['freezes'] as num?)?.toInt() ?? 0,
      freezeWeek: (j['freezeWeek'] as String?) ?? '',
      counters: ints(j['counters']),
      dayCounts: ints(j['dayCounts']),
      dayKey: (j['dayKey'] as String?) ?? '',
      weekCounts: ints(j['weekCounts']),
      weekKey: (j['weekKey'] as String?) ?? '',
      badges: strs(j['badges']),
      lessons: strs(j['lessons']),
      flags: strs(j['flags']),
      moneyCalcUses: (j['moneyCalcUses'] as num?)?.toInt() ?? 0,
      perfectGames: (j['perfectGames'] as num?)?.toInt() ?? 0,
      spent: (j['spent'] as num?)?.toInt() ?? 0,
    );
  }

  ProgressState _copy({
    int? points,
    int? streak,
    String? lastDay,
    int? freezes,
    String? freezeWeek,
    Map<String, int>? counters,
    Map<String, int>? dayCounts,
    String? dayKey,
    Map<String, int>? weekCounts,
    String? weekKey,
    Set<String>? badges,
    Set<String>? lessons,
    Set<String>? flags,
    int? moneyCalcUses,
    int? perfectGames,
    int? spent,
  }) =>
      ProgressState(
        points: points ?? this.points,
        streak: streak ?? this.streak,
        lastDay: lastDay ?? this.lastDay,
        freezes: freezes ?? this.freezes,
        freezeWeek: freezeWeek ?? this.freezeWeek,
        counters: counters ?? this.counters,
        dayCounts: dayCounts ?? this.dayCounts,
        dayKey: dayKey ?? this.dayKey,
        weekCounts: weekCounts ?? this.weekCounts,
        weekKey: weekKey ?? this.weekKey,
        badges: badges ?? this.badges,
        lessons: lessons ?? this.lessons,
        flags: flags ?? this.flags,
        moneyCalcUses: moneyCalcUses ?? this.moneyCalcUses,
        perfectGames: perfectGames ?? this.perfectGames,
        spent: spent ?? this.spent,
      );

  /// The state after one action at [now]. [awarded] is 0 when a cap refused it.
  /// Nothing is awarded twice for the same lesson id.
  (ProgressState, int) award(ProgressAction action, DateTime now, {String? id, bool perfect = false}) {
    final rule = actionRules[action]!;
    final day = dayOf(now), week = weekOf(now);
    final dayCounts = dayKey == day ? Map<String, int>.from(this.dayCounts) : <String, int>{};
    final weekCounts = weekKey == week ? Map<String, int>.from(this.weekCounts) : <String, int>{};
    final name = action.name;
    if (rule.perDay != null && (dayCounts[name] ?? 0) >= rule.perDay!) return (this, 0);
    if (rule.perWeek != null && (weekCounts[name] ?? 0) >= rule.perWeek!) return (this, 0);
    final lessons = Set<String>.from(this.lessons);
    if (action == ProgressAction.lesson && id != null) {
      if (lessons.contains(id)) return (this, 0);
      lessons.add(id);
    }

    final counters = Map<String, int>.from(this.counters);
    counters[name] = (counters[name] ?? 0) + 1;
    dayCounts[name] = (dayCounts[name] ?? 0) + 1;
    weekCounts[name] = (weekCounts[name] ?? 0) + 1;

    var next = _copy(
      points: points + rule.points,
      counters: counters,
      dayCounts: dayCounts,
      weekCounts: weekCounts,
      dayKey: day,
      weekKey: week,
      lessons: lessons,
      moneyCalcUses: action == ProgressAction.correction ? moneyCalcUses : moneyCalcUses,
    );
    if (action == ProgressAction.correction) {
      // a correction also counts as the day's real action, but never as a clean scan
    }
    next = next._touchDay(day, week, now);
    if (action == ProgressAction.gameWin && perfect) next = next._copy(perfectGames: next.perfectGames + 1);
    next = next._withEarnedBadges();
    return (next, rule.points);
  }

  /// Records the money calculator being used, with its own badge counter.
  (ProgressState, int) useMoneyCalculator(DateTime now) {
    final day = dayOf(now), week = weekOf(now);
    var next = _copy(moneyCalcUses: moneyCalcUses + 1);
    next = next._copy(
      dayCounts: dayKey == day ? next.dayCounts : const {},
      weekCounts: weekKey == week ? next.weekCounts : const {},
      dayKey: day,
      weekKey: week,
    );
    next = next._touchDay(day, week, now)._withEarnedBadges();
    return (next, 0);
  }

  ProgressState setFlag(String flag) => _copy(flags: {...flags, flag})._withEarnedBadges();

  ProgressState _touchDay(String day, String week, DateTime now) {
    if (lastDay == day) return this;
    final yesterday = dayOf(DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1)));
    var streak = this.streak, freezes = this.freezes, freezeWeek = this.freezeWeek;
    if (lastDay == yesterday) {
      streak += 1;
    } else if (lastDay.isNotEmpty && freezes > 0 && freezeWeek != week) {
      freezes -= 1;
      freezeWeek = week;
      streak += 1;
    } else {
      streak = 1;
    }
    if (streak > 0 && streak % 7 == 0 && freezes < 2) freezes += 1;
    return _copy(streak: streak, lastDay: day, freezes: freezes, freezeWeek: freezeWeek);
  }

  ProgressState _withEarnedBadges() {
    final earnedIds = Set<String>.from(badges);
    for (final b in progressBadges) {
      if (b.earned(this)) earnedIds.add(b.id);
    }
    return earnedIds.length == badges.length ? this : _copy(badges: earnedIds);
  }
}

final progressBadges = <ProgressBadge>[
  ProgressBadge('first_scan', 'أول فرز', 'First sort', (s) => s.counter('scanConfirmed') >= 1),
  ProgressBadge('sharp_eye', 'عين مظبوطة', 'Sharp eye', (s) => s.counter('scanConfirmed') >= 50 && s.counter('correction') == 0),
  ProgressBadge('scale_awake', 'الميزان صاحي', 'Scale awake', (s) => s.moneyCalcUses >= 10),
  ProgressBadge('full_bag', 'كيس مليان', 'Full bag', (s) => s.hasFlag('bag10')),
  ProgressBadge('week_streak', 'أسبوع ثابت', 'Steady week', (s) => s.streak >= 7),
  ProgressBadge('month_streak', 'شهر على الخط', 'A month on the line', (s) => s.streak >= 30),
  ProgressBadge('flawless', 'من غير غلطة', 'Flawless', (s) => s.perfectGames >= 3),
  ProgressBadge('area_guide', 'دليل الحتة', 'Local guide', (s) => s.counter('savedCentre') >= 5 && s.hasFlag('contacted')),
  ProgressBadge('hard_stuff', 'الحاجات الصعبة', 'The hard stuff', (s) => s.lessons.containsAll({'oil', 'batteries', 'electronics'})),
  ProgressBadge('first_pickup', 'أول استلام', 'First pickup', (s) => s.counter('pickupDone') >= 1),
];
