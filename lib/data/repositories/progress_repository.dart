import 'package:sudoku/core/theme/board_themes.dart';

import '../datasources/game_history_dao.dart';
import '../datasources/progress_store.dart';
import '../models/difficulty.dart';
import '../models/player_progress.dart';

class ProgressRepository {
  final GameHistoryDao _dao;
  final ProgressStore _store;

  ProgressRepository({GameHistoryDao? dao, ProgressStore? store})
    : _dao = dao ?? GameHistoryDao(),
      _store = store ?? ProgressStore();

  Future<PlayerProgress> load() async {
    final results = await Future.wait<Object>([
      _dao.countWins(),
      _dao.countWins(difficulties: [Difficulty.hard, Difficulty.impossible]),
      _store.getDailyCompleted(),
      _store.getTimeAttackBest(),
    ]);
    return PlayerProgress(
      wins: results[0] as int,
      hardWins: results[1] as int,
      dailyCompleted: results[2] as Set<String>,
      timeAttackBest: results[3] as int,
    );
  }

  Future<void> markDailyCompleted(String dateKey) =>
      _store.addDailyCompleted(dateKey);

  /// Saves [solved] if it beats the record. Returns true when it did.
  Future<bool> submitTimeAttackScore(int solved) async {
    final best = await _store.getTimeAttackBest();
    if (solved <= best) return false;
    await _store.setTimeAttackBest(solved);
    return true;
  }

  Future<String> getBoardTheme() async =>
      (await _store.getBoardTheme()) ?? BoardThemes.defaultId;

  Future<void> setBoardTheme(String id) => _store.setBoardTheme(id);

  /// Themes that are unlocked now but the player hasn't been told about yet.
  /// Marks them as seen, so each unlock is announced exactly once.
  Future<List<BoardTheme>> claimNewUnlocks() async {
    final progress = await load();
    final seen = await _store.getSeenUnlocks();
    final fresh = BoardThemes.all
        .where((t) => t.id != BoardThemes.defaultId)
        .where((t) => t.isUnlocked(progress) && !seen.contains(t.id))
        .toList();
    if (fresh.isNotEmpty) {
      await _store.setSeenUnlocks({...seen, ...fresh.map((t) => t.id)});
    }
    return fresh;
  }
}
