import 'package:flutter/material.dart';
import 'package:sudoku/core/progression/ranks.dart';
import 'package:sudoku/core/theme/board_themes.dart';
import 'package:sudoku/data/models/difficulty.dart';
import 'package:sudoku/data/models/player_progress.dart';

/// Medal colors. A single-level achievement is always gold.
class BadgeTier {
  BadgeTier._();

  static const bronze = Color(0xFFD98B4A);
  static const silver = Color(0xFFC9D3DD);
  static const gold = Color(0xFFFFD23F);

  static const names = ['Bronze', 'Silver', 'Gold'];

  /// Color for having earned [level] (1-based) of [levels] tiers.
  static Color color(int level, int levels) {
    if (levels == 1) return gold;
    return [bronze, silver, gold][(level - 1).clamp(0, 2)];
  }

  static String name(int level, int levels) =>
      levels == 1 ? 'Gold' : names[(level - 1).clamp(0, 2)];
}

/// One achievement with 1 or 3 tiers. The player's level is how many of
/// [thresholds] their current [value] has reached.
class Achievement {
  final String id;
  final String name;
  final IconData icon;

  /// Ascending targets, one per tier.
  final List<int> thresholds;

  final int Function(PlayerProgress p) value;

  /// What reaching tier [i] (0-based) takes, e.g. "Win 10 games".
  final String Function(int i) goal;

  const Achievement({
    required this.id,
    required this.name,
    required this.icon,
    required this.thresholds,
    required this.value,
    required this.goal,
  });

  int get levels => thresholds.length;

  int levelFor(PlayerProgress p) {
    final v = value(p);
    return thresholds.where((t) => v >= t).length;
  }
}

/// A newly earned achievement level, for announcements.
@immutable
class EarnedBadge {
  final Achievement achievement;
  final int level;

  const EarnedBadge(this.achievement, this.level);

  Color get color => BadgeTier.color(level, achievement.levels);
}

class Achievements {
  Achievements._();

  static String _plural(int n, String one, [String? many]) =>
      n == 1 ? one : (many ?? '${one}s');

  static int _speedLevel(PlayerProgress p) {
    final best = p.bestTimes;
    bool under(Difficulty d, int s) => (best[d] ?? 1 << 30) < s;
    var level = 0;
    if (under(Difficulty.easy, 180)) level++;
    if (under(Difficulty.medium, 360)) level++;
    if (under(Difficulty.hard, 600)) level++;
    return level;
  }

  static final List<Achievement> all = [
    Achievement(
      id: 'solver',
      name: 'Puzzle Solver',
      icon: Icons.check_circle_rounded,
      thresholds: const [1, 10, 50],
      value: (p) => p.wins,
      goal: (i) {
        final n = const [1, 10, 50][i];
        return 'Win $n ${_plural(n, 'game')}';
      },
    ),
    Achievement(
      id: 'flawless',
      name: 'Flawless',
      icon: Icons.verified_rounded,
      thresholds: const [1, 10, 25],
      value: (p) => p.flawlessWins,
      goal: (i) {
        final n = const [1, 10, 25][i];
        return 'Win $n ${_plural(n, 'game')} with no mistakes';
      },
    ),
    Achievement(
      id: 'pure_logic',
      name: 'Pure Logic',
      icon: Icons.psychology_rounded,
      thresholds: const [1, 10, 25],
      value: (p) => p.noHintWins,
      goal: (i) {
        final n = const [1, 10, 25][i];
        return 'Win $n ${_plural(n, 'game')} without hints';
      },
    ),
    Achievement(
      id: 'speed',
      name: 'Speed Demon',
      icon: Icons.bolt_rounded,
      thresholds: const [1, 2, 3],
      value: _speedLevel,
      goal: (i) => const [
        'Win Easy in under 3:00',
        'Also win Medium in under 6:00',
        'Also win Hard in under 10:00',
      ][i],
    ),
    Achievement(
      id: 'hard_hitter',
      name: 'Hard Hitter',
      icon: Icons.fitness_center_rounded,
      thresholds: const [1, 5, 20],
      value: (p) => p.hardWins,
      goal: (i) {
        final n = const [1, 5, 20][i];
        return 'Win $n Hard or Impossible ${_plural(n, 'game')}';
      },
    ),
    Achievement(
      id: 'impossible',
      name: 'Mission Impossible',
      icon: Icons.whatshot_rounded,
      thresholds: const [1, 3, 10],
      value: (p) => p.impossibleWins,
      goal: (i) {
        final n = const [1, 3, 10][i];
        return 'Win $n Impossible ${_plural(n, 'game')}';
      },
    ),
    Achievement(
      id: 'daily',
      name: 'Daily Devotee',
      icon: Icons.calendar_month_rounded,
      thresholds: const [1, 10, 30],
      value: (p) => p.dailyCompleted.length,
      goal: (i) {
        final n = const [1, 10, 30][i];
        return 'Complete $n Daily ${_plural(n, 'Challenge')}';
      },
    ),
    Achievement(
      id: 'streak',
      name: 'On Fire',
      icon: Icons.local_fire_department_rounded,
      thresholds: const [3, 7, 30],
      value: (p) => p.bestStreak,
      goal: (i) => 'Reach a ${const [3, 7, 30][i]}-day streak',
    ),
    Achievement(
      id: 'time_attack',
      name: 'Time Bender',
      icon: Icons.hourglass_bottom_rounded,
      thresholds: const [3, 6, 10],
      value: (p) => p.timeAttackBest,
      goal: (i) => 'Solve ${const [3, 6, 10][i]} puzzles in one Time Attack',
    ),
    Achievement(
      id: 'zen',
      name: 'Inner Peace',
      icon: Icons.spa_rounded,
      thresholds: const [1, 5, 20],
      value: (p) => p.zenSolved,
      goal: (i) {
        final n = const [1, 5, 20][i];
        return 'Finish $n Zen ${_plural(n, 'puzzle')}';
      },
    ),
    Achievement(
      id: 'dedicated',
      name: 'Dedicated',
      icon: Icons.grid_on_rounded,
      thresholds: const [10, 50, 200],
      value: (p) => p.gamesPlayed,
      goal: (i) => 'Play ${const [10, 50, 200][i]} games',
    ),
    Achievement(
      id: 'collector',
      name: 'Collector',
      icon: Icons.palette_rounded,
      thresholds: const [2, 4, 6],
      value: (p) => BoardThemes.all.where((t) => t.isUnlocked(p)).length,
      goal: (i) => 'Unlock ${const [2, 4, 6][i]} board themes',
    ),
    Achievement(
      id: 'climber',
      name: 'Climber',
      icon: Icons.trending_up_rounded,
      thresholds: const [2, 4, 6],
      value: (p) => Ranks.forXp(p.xp).index,
      goal: (i) => 'Reach the rank of ${Ranks.all[const [2, 4, 6][i]].name}',
    ),
    Achievement(
      id: 'night_owl',
      name: 'Night Owl',
      icon: Icons.nightlight_round,
      thresholds: const [1],
      value: (p) => p.nightOwlWins,
      goal: (_) => 'Win a game between midnight and 5 AM',
    ),
  ];

  /// Total number of badges (every tier of every achievement).
  static int get totalBadges => all.fold(0, (n, a) => n + a.levels);

  static int earnedBadges(PlayerProgress p) =>
      all.fold(0, (n, a) => n + a.levelFor(p));

  static Achievement? byId(String id) {
    for (final a in all) {
      if (a.id == id) return a;
    }
    return null;
  }
}
