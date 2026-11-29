import 'package:sudoku/core/progression/achievements.dart';
import 'package:sudoku/core/progression/ranks.dart';
import 'package:sudoku/core/theme/board_themes.dart';

import '../datasources/game_history_dao.dart';
import '../datasources/progress_store.dart';
import '../models/difficulty.dart';
import '../models/game_mode.dart';
import '../models/player_progress.dart';

/// What a finished game did to the player's progression.
class ProgressUpdate {
  final XpAward award;
  final int totalXp;

  /// Set when the game pushed the player into a new rank.
  final Rank? rankUp;

  const ProgressUpdate({
    required this.award,
    required this.totalXp,
    this.rankUp,
  });
}

class ProgressRepository {
  final GameHistoryDao _dao;
  final ProgressStore _store;

  ProgressRepository({GameHistoryDao? dao, ProgressStore? store})
    : _dao = dao ?? GameHistoryDao(),
      _store = store ?? ProgressStore();

  Future<PlayerProgress> load() async {
    final hard = [Difficulty.hard, Difficulty.impossible];
    final r = await Future.wait<Object?>([
      _dao.countWins(), // 0
      _dao.countWins(difficulties: hard), // 1
      _dao.countWins(difficulties: [Difficulty.impossible]), // 2
      _dao.countWins(flawlessOnly: true), // 3
      _dao.countGames(), // 4
      _store.getDailyCompleted(), // 5
      _store.getTimeAttackBest(), // 6
      _store.getCounter(ProgressStore.counterZenSolved), // 7
      _store.getCounter(ProgressStore.counterNoHintWins), // 8
      _store.getCounter(ProgressStore.counterNightOwlWins), // 9
      _store.getXp(), // 10
      for (final d in Difficulty.values) _dao.getBestTime(d), // 11..14
    ]);
    return PlayerProgress(
      wins: r[0] as int,
      hardWins: r[1] as int,
      impossibleWins: r[2] as int,
      flawlessWins: r[3] as int,
      gamesPlayed: r[4] as int,
      dailyCompleted: r[5] as Set<String>,
      timeAttackBest: r[6] as int,
      zenSolved: r[7] as int,
      noHintWins: r[8] as int,
      nightOwlWins: r[9] as int,
      xp: r[10] as int,
      bestTimes: {
        for (final (i, d) in Difficulty.values.indexed) d: r[11 + i] as int?,
      },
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

  /// Updates the counters history can't answer and adds the game's XP.
  /// Call once per finished game, after its history record is saved.
  Future<ProgressUpdate> recordGame({
    required GameMode mode,
    required Difficulty difficulty,
    required bool won,
    required int durationSeconds,
    required int mistakes,
    required int hintsUsed,
    int solved = 0,
    int streak = 0,
    DateTime? finishedAt,
  }) async {
    if (won && mode == GameMode.zen) {
      await _store.incrementCounter(ProgressStore.counterZenSolved);
    }
    if (won && mode.recordsHistory) {
      if (hintsUsed == 0) {
        await _store.incrementCounter(ProgressStore.counterNoHintWins);
      }
      if ((finishedAt ?? DateTime.now()).hour < 5) {
        await _store.incrementCounter(ProgressStore.counterNightOwlWins);
      }
    }

    final award = XpRules.forGame(
      mode: mode,
      difficulty: difficulty,
      won: won,
      durationSeconds: durationSeconds,
      mistakes: mistakes,
      hintsUsed: hintsUsed,
      solved: solved,
      streak: streak,
    );
    final before = await _store.getXp();
    final after = before + award.total;
    await _store.setXp(after);

    final oldRank = Ranks.forXp(before);
    final newRank = Ranks.forXp(after);
    return ProgressUpdate(
      award: award,
      totalXp: after,
      rankUp: newRank.index > oldRank.index ? newRank : null,
    );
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

  /// Achievement levels reached since the last announcement (highest new
  /// level per achievement). Marks them as seen.
  Future<List<EarnedBadge>> claimNewAchievements() async {
    final progress = await load();
    final seen = await _store.getSeenAchievements();
    final fresh = <EarnedBadge>[];
    final updated = Map<String, int>.from(seen);
    for (final a in Achievements.all) {
      final level = a.levelFor(progress);
      if (level > (seen[a.id] ?? 0)) {
        fresh.add(EarnedBadge(a, level));
        updated[a.id] = level;
      }
    }
    if (fresh.isNotEmpty) await _store.setSeenAchievements(updated);
    return fresh;
  }
}
