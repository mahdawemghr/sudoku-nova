import 'package:shared_preferences/shared_preferences.dart';

/// Long-term progress that isn't a single game record: daily completions,
/// Time Attack record, the chosen board theme, and which unlocks the
/// player has already been told about.
class ProgressStore {
  static const _keyDailyCompleted = 'daily_completed_dates';
  static const _keyTimeAttackBest = 'time_attack_best';
  static const _keyBoardTheme = 'board_theme';
  static const _keySeenUnlocks = 'seen_theme_unlocks';

  static const _keyXp = 'player_xp';
  static const _keySeenAchievements = 'seen_achievement_levels';

  /// Simple counters (Zen solves, no-hint wins, night wins).
  static const counterZenSolved = 'count_zen_solved';
  static const counterNoHintWins = 'count_no_hint_wins';
  static const counterNightOwlWins = 'count_night_owl_wins';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<int> getCounter(String key) async =>
      (await _prefs).getInt(key) ?? 0;

  Future<void> incrementCounter(String key) async {
    final prefs = await _prefs;
    await prefs.setInt(key, (prefs.getInt(key) ?? 0) + 1);
  }

  Future<int> getXp() async => (await _prefs).getInt(_keyXp) ?? 0;

  Future<void> setXp(int xp) async => (await _prefs).setInt(_keyXp, xp);

  /// Achievement id → highest level the player has already been told about.
  Future<Map<String, int>> getSeenAchievements() async {
    final raw = (await _prefs).getStringList(_keySeenAchievements) ?? const [];
    return {
      for (final entry in raw)
        if (entry.contains(':'))
          entry.split(':').first: int.tryParse(entry.split(':').last) ?? 0,
    };
  }

  Future<void> setSeenAchievements(Map<String, int> levels) async {
    await (await _prefs).setStringList(
      _keySeenAchievements,
      [for (final e in levels.entries) '${e.key}:${e.value}'],
    );
  }

  Future<Set<String>> getDailyCompleted() async {
    final prefs = await _prefs;
    return (prefs.getStringList(_keyDailyCompleted) ?? const []).toSet();
  }

  Future<void> addDailyCompleted(String dateKey) async {
    final prefs = await _prefs;
    final set = (prefs.getStringList(_keyDailyCompleted) ?? const []).toSet()
      ..add(dateKey);
    await prefs.setStringList(_keyDailyCompleted, set.toList()..sort());
  }

  Future<int> getTimeAttackBest() async {
    final prefs = await _prefs;
    return prefs.getInt(_keyTimeAttackBest) ?? 0;
  }

  Future<void> setTimeAttackBest(int value) async {
    final prefs = await _prefs;
    await prefs.setInt(_keyTimeAttackBest, value);
  }

  Future<String?> getBoardTheme() async {
    final prefs = await _prefs;
    return prefs.getString(_keyBoardTheme);
  }

  Future<void> setBoardTheme(String id) async {
    final prefs = await _prefs;
    await prefs.setString(_keyBoardTheme, id);
  }

  Future<Set<String>> getSeenUnlocks() async {
    final prefs = await _prefs;
    return (prefs.getStringList(_keySeenUnlocks) ?? const []).toSet();
  }

  Future<void> setSeenUnlocks(Set<String> ids) async {
    final prefs = await _prefs;
    await prefs.setStringList(_keySeenUnlocks, ids.toList());
  }
}
