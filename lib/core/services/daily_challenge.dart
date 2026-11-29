import 'package:sudoku/data/models/difficulty.dart';

/// Everything that makes "today's puzzle" the same for every player:
/// a date key, a seed derived from it, and a difficulty that rotates
/// through the week.
class DailyChallenge {
  DailyChallenge._();

  /// `yyyy-MM-dd` for [date] in local time (defaults to today).
  static String keyFor([DateTime? date]) {
    final d = date ?? DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  static DateTime dateFromKey(String key) {
    final p = key.split('-').map(int.parse).toList();
    // UTC midnight so day arithmetic never trips over daylight-saving shifts.
    return DateTime.utc(p[0], p[1], p[2]);
  }

  /// Deterministic seed for the puzzle generator, e.g. 20261129.
  static int seedFor(String key) => int.parse(key.replaceAll('-', ''));

  /// Mon–Tue easy, Wed–Thu medium, Fri–Sun hard.
  static Difficulty difficultyFor(String key) {
    switch (dateFromKey(key).weekday) {
      case DateTime.monday:
      case DateTime.tuesday:
        return Difficulty.easy;
      case DateTime.wednesday:
      case DateTime.thursday:
        return Difficulty.medium;
      default:
        return Difficulty.hard;
    }
  }

  /// Current streak: consecutive completed days ending today — or ending
  /// yesterday, so the streak doesn't look broken before today's puzzle
  /// is played.
  static int currentStreak(Set<String> completed, [DateTime? now]) {
    var day = _dateOnly(now ?? DateTime.now());
    if (!completed.contains(keyFor(day))) {
      day = day.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (completed.contains(keyFor(day))) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Longest run of consecutive completed days ever.
  static int bestStreak(Set<String> completed) {
    final days = completed.map(dateFromKey).toList()..sort();
    var best = 0;
    var run = 0;
    DateTime? prev;
    for (final d in days) {
      run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }

  /// The local calendar date of [d], as UTC midnight (see [dateFromKey]).
  static DateTime _dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);
}
