import 'package:flutter/foundation.dart';
import 'package:sudoku/core/services/daily_challenge.dart';
import 'package:sudoku/data/models/difficulty.dart';

/// Everything the menu, unlocks, ranks and achievements need to know about
/// the player's long-term progress.
@immutable
class PlayerProgress {
  /// Won Classic + Daily games.
  final int wins;

  /// Won games on Hard or Impossible.
  final int hardWins;

  /// Won games on Impossible.
  final int impossibleWins;

  /// Won games with zero mistakes.
  final int flawlessWins;

  /// Classic + Daily games finished, won or lost.
  final int gamesPlayed;

  /// `yyyy-MM-dd` keys of completed Daily Challenges.
  final Set<String> dailyCompleted;

  /// Most puzzles solved in a single Time Attack run.
  final int timeAttackBest;

  /// Zen puzzles finished.
  final int zenSolved;

  /// Classic + Daily wins without using a hint.
  final int noHintWins;

  /// Wins finished between midnight and 5 AM.
  final int nightOwlWins;

  /// Total experience points.
  final int xp;

  /// Best winning time per difficulty, in seconds.
  final Map<Difficulty, int?> bestTimes;

  const PlayerProgress({
    this.wins = 0,
    this.hardWins = 0,
    this.impossibleWins = 0,
    this.flawlessWins = 0,
    this.gamesPlayed = 0,
    this.dailyCompleted = const {},
    this.timeAttackBest = 0,
    this.zenSolved = 0,
    this.noHintWins = 0,
    this.nightOwlWins = 0,
    this.xp = 0,
    this.bestTimes = const {},
  });

  int get currentStreak => DailyChallenge.currentStreak(dailyCompleted);

  int get bestStreak => DailyChallenge.bestStreak(dailyCompleted);

  bool get dailyDoneToday => dailyCompleted.contains(DailyChallenge.keyFor());
}
