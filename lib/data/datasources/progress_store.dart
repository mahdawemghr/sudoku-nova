import 'package:shared_preferences/shared_preferences.dart';

/// Long-term progress that isn't a single game record: daily completions,
/// Time Attack record, the chosen board theme, and which unlocks the
/// player has already been told about.
class ProgressStore {
  static const _keyDailyCompleted = 'daily_completed_dates';
  static const _keyTimeAttackBest = 'time_attack_best';
  static const _keyBoardTheme = 'board_theme';
  static const _keySeenUnlocks = 'seen_theme_unlocks';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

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
