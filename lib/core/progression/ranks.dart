import 'package:flutter/material.dart';
import 'package:sudoku/data/models/difficulty.dart';
import 'package:sudoku/data/models/game_mode.dart';

/// A step on the player's XP ladder.
@immutable
class Rank {
  final int index;
  final String name;
  final int minXp;
  final IconData icon;
  final Color color;

  const Rank(this.index, this.name, this.minXp, this.icon, this.color);
}

class Ranks {
  Ranks._();

  static const List<Rank> all = [
    Rank(0, 'Rookie', 0, Icons.eco_rounded, Color(0xFF8BA3B0)),
    Rank(1, 'Apprentice', 300, Icons.school_rounded, Color(0xFF6EE7B7)),
    Rank(2, 'Solver', 800, Icons.extension_rounded, Color(0xFF00F5FF)),
    Rank(3, 'Strategist', 1800, Icons.psychology_rounded, Color(0xFF60A5FA)),
    Rank(4, 'Expert', 3500, Icons.military_tech_rounded, Color(0xFFBF5FFF)),
    Rank(5, 'Master', 6000, Icons.workspace_premium_rounded, Color(0xFFFF4FB8)),
    Rank(6, 'Grandmaster', 10000, Icons.diamond_rounded, Color(0xFFFF9F1C)),
    Rank(7, 'Legend', 15000, Icons.auto_awesome_rounded, Color(0xFFFFD23F)),
  ];

  static Rank forXp(int xp) => all.lastWhere((r) => xp >= r.minXp);

  /// The rank after [rank], or null at the top.
  static Rank? next(Rank rank) =>
      rank.index + 1 < all.length ? all[rank.index + 1] : null;

  /// 0–1 progress from the current rank to the next (1 at the top rank).
  static double progress(int xp) {
    final r = forXp(xp);
    final n = next(r);
    if (n == null) return 1;
    return (xp - r.minXp) / (n.minXp - r.minXp);
  }
}

/// One line of an XP award, e.g. ("Flawless", 35).
typedef XpLine = (String label, int amount);

@immutable
class XpAward {
  final List<XpLine> lines;

  const XpAward(this.lines);

  int get total => lines.fold(0, (sum, l) => sum + l.$2);
}

/// How much XP a finished game is worth.
class XpRules {
  XpRules._();

  static const _base = {
    Difficulty.easy: 40,
    Difficulty.medium: 70,
    Difficulty.hard: 110,
    Difficulty.impossible: 180,
  };

  /// Finishing under this many seconds earns the speed bonus.
  static const parSeconds = {
    Difficulty.easy: 5 * 60,
    Difficulty.medium: 10 * 60,
    Difficulty.hard: 15 * 60,
    Difficulty.impossible: 25 * 60,
  };

  static const int lossXp = 10;
  static const int timeAttackXpPerPuzzle = 30;

  static XpAward forGame({
    required GameMode mode,
    required Difficulty difficulty,
    required bool won,
    required int durationSeconds,
    required int mistakes,
    required int hintsUsed,
    int solved = 0,
    int streak = 0,
  }) {
    if (mode == GameMode.timeAttack) {
      return XpAward([
        if (solved > 0)
          (
            '$solved puzzle${solved == 1 ? '' : 's'} solved',
            solved * timeAttackXpPerPuzzle,
          ),
      ]);
    }
    if (!won) {
      // A loss still counts as practice — but only where it could be lost.
      return XpAward([if (mode.usesLives) ('Good effort', lossXp)]);
    }

    final base = _base[difficulty]!;
    if (mode == GameMode.zen) {
      // No clock, no pressure — and no bonuses.
      return XpAward([('Zen solve', (base * 0.5).round())]);
    }

    return XpAward([
      ('${difficulty.displayName} win', base),
      if (mistakes == 0) ('Flawless', (base * 0.5).round()),
      if (hintsUsed == 0) ('No hints', (base * 0.25).round()),
      if (durationSeconds < parSeconds[difficulty]!)
        ('Speedy', (base * 0.25).round()),
      if (mode == GameMode.daily) ('Daily Challenge', 50),
      if (mode == GameMode.daily && streak > 1)
        ('$streak-day streak', (streak * 5).clamp(0, 50)),
    ]);
  }
}
