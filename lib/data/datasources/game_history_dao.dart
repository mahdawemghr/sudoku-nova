import '../models/difficulty.dart';
import '../models/game_record.dart';
import 'database_helper.dart';

class GameHistoryDao {
  static const _table = 'game_history';

  final DatabaseHelper _helper;

  GameHistoryDao({DatabaseHelper? helper})
    : _helper = helper ?? DatabaseHelper.instance;

  Future<int> insert(GameRecord record) async {
    final db = await _helper.database;
    return db.insert(_table, record.toMap());
  }

  Future<List<GameRecord>> getAll() async {
    final db = await _helper.database;
    final rows = await db.query(_table, orderBy: 'completed_at DESC');
    return rows.map(GameRecord.fromMap).toList();
  }

  /// Returns the best (minimum) duration in seconds for won games of [difficulty].
  /// Returns null if no won game exists for that difficulty.
  Future<int?> getBestTime(Difficulty difficulty) async {
    final db = await _helper.database;
    final result = await db.rawQuery(
      'SELECT MIN(duration_seconds) AS best FROM $_table WHERE won = 1 AND difficulty = ?',
      [difficulty.label],
    );
    if (result.isEmpty) return null;
    return result.first['best'] as int?;
  }

  /// Number of won games, optionally only for the given [difficulties]
  /// and/or only those finished without a mistake.
  Future<int> countWins({
    List<Difficulty>? difficulties,
    bool flawlessOnly = false,
  }) async {
    final db = await _helper.database;
    var where = flawlessOnly ? 'won = 1 AND mistakes = 0' : 'won = 1';
    final args = <Object>[];
    if (difficulties != null && difficulties.isNotEmpty) {
      where +=
          ' AND difficulty IN (${List.filled(difficulties.length, '?').join(',')})';
      args.addAll(difficulties.map((d) => d.label));
    }
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM $_table WHERE $where',
      args,
    );
    return (result.first['n'] as int?) ?? 0;
  }

  Future<GameRecord?> getById(int id) async {
    final db = await _helper.database;
    final rows = await db.query(_table, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : GameRecord.fromMap(rows.first);
  }

  /// Fills in the XP for a saved game (known only after progression runs).
  Future<void> updateXp(int id, int xp) async {
    final db = await _helper.database;
    await db.update(_table, {'xp': xp}, where: 'id = ?', whereArgs: [id]);
  }

  /// Number of finished games, won or lost.
  Future<int> countGames() async {
    final db = await _helper.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS n FROM $_table');
    return (result.first['n'] as int?) ?? 0;
  }

  Future<void> deleteAll() async {
    final db = await _helper.database;
    await db.delete(_table);
  }
}
