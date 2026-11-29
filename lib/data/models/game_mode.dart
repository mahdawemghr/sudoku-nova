/// How a game is played. Classic is the original mode; the others change
/// the rules around the same board.
enum GameMode {
  /// Pick a difficulty, beat the clock, lives and hints are limited.
  classic,

  /// One shared puzzle per day; finishing it keeps your streak alive.
  daily,

  /// Solve as many easy puzzles as possible before the countdown ends.
  timeAttack,

  /// No timer, no lives, unlimited hints — just play.
  zen;

  String get label => name;

  String get displayName {
    switch (this) {
      case GameMode.classic:
        return 'Classic';
      case GameMode.daily:
        return 'Daily Challenge';
      case GameMode.timeAttack:
        return 'Time Attack';
      case GameMode.zen:
        return 'Zen';
    }
  }

  /// Whether finished games count toward history and best times.
  bool get recordsHistory => this == GameMode.classic || this == GameMode.daily;

  /// Whether mistakes cost lives (and can end the game).
  bool get usesLives => this == GameMode.classic || this == GameMode.daily;

  static GameMode fromString(String? s) {
    for (final m in GameMode.values) {
      if (m.name == s) return m;
    }
    return GameMode.classic;
  }
}

/// Rules for Time Attack runs.
class TimeAttackRules {
  TimeAttackRules._();

  /// Length of a run, in seconds.
  static const int durationSeconds = 10 * 60;

  /// Seconds added to the clock for every wrong number.
  static const int mistakePenaltySeconds = 15;

  /// Hints available for the whole run.
  static const int hints = 3;
}

/// Hint count shown as "∞" in Zen mode.
const int kZenHints = 999;
