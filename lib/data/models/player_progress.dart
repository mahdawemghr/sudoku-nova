import 'package:flutter/foundation.dart';
import 'package:sudoku/core/services/daily_challenge.dart';

/// Everything the menu, unlocks and streak counter need to know about the
/// player's long-term progress.
@immutable
class PlayerProgress {
  /// Won Classic + Daily games.
  final int wins;

  /// Won games on Hard or Impossible.
  final int hardWins;

  /// `yyyy-MM-dd` keys of completed Daily Challenges.
  final Set<String> dailyCompleted;

  /// Most puzzles solved in a single Time Attack run.
  final int timeAttackBest;

  const PlayerProgress({
    this.wins = 0,
    this.hardWins = 0,
    this.dailyCompleted = const {},
    this.timeAttackBest = 0,
  });

  int get currentStreak => DailyChallenge.currentStreak(dailyCompleted);

  int get bestStreak => DailyChallenge.bestStreak(dailyCompleted);

  bool get dailyDoneToday => dailyCompleted.contains(DailyChallenge.keyFor());
}
