import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku/core/services/daily_challenge.dart';
import 'package:sudoku/core/services/rewarded_ad_service.dart';
import 'package:sudoku/data/datasources/progress_store.dart';
import 'package:sudoku/data/repositories/progress_repository.dart';
import 'package:sudoku/core/services/sound_service.dart';
import 'package:sudoku/data/datasources/game_history_dao.dart';
import 'package:sudoku/data/datasources/settings_store.dart';
import 'package:sudoku/data/models/difficulty.dart';
import 'package:sudoku/data/models/game_mode.dart';
import 'package:sudoku/data/models/game_record.dart';
import 'package:sudoku/data/models/saved_game.dart';
import 'package:sudoku/data/repositories/game_repository.dart';
import 'package:sudoku/data/repositories/stats_repository.dart';
import 'package:sudoku/features/game/controller/game_controller.dart';
import 'package:sudoku/features/game/state/game_state.dart';

/// No-op sound player — avoids constructing a real SoundService, which
/// eagerly creates a platform AudioPlayer outside of a running app.
class _FakeSoundPlayer implements GameSoundPlayer {
  @override
  void setSoundEnabled(bool enabled) {}
  @override
  Future<void> playCorrect() async {}
  @override
  Future<void> playWrong() async {}
  @override
  Future<void> playWin() async {}
  @override
  Future<void> playLose() async {}
  @override
  Future<void> playHint() async {}
  @override
  Future<void> playUndo() async {}
  @override
  Future<void> playErase() async {}
  @override
  Future<void> playTap() async {}
  @override
  Future<void> playSelect() async {}
  @override
  Future<void> playDismiss() async {}
}

/// Controllable rewarded-ad fake. `nextShowResult` controls what `show()`
/// resolves to; defaults to "reward earned" since most revive tests want
/// a successful ad.
class _FakeAdProvider implements RewardedAdProvider {
  bool nextShowResult = true;
  int preloadCalls = 0;
  int showCalls = 0;

  @override
  void preload() => preloadCalls++;

  @override
  Future<bool> show() async {
    showCalls++;
    return nextShowResult;
  }
}

/// In-memory fakes so tests never touch real sqflite/shared_preferences.
class _FakeSettingsStore extends SettingsStore {
  SavedGame? saved;

  @override
  Future<SavedGame?> getSavedGame() async => saved;

  @override
  Future<void> setSavedGame(SavedGame? game) async => saved = game;
}

/// Simulates a persistence failure (e.g. disk full) on every save.
class _ThrowingSettingsStore extends SettingsStore {
  @override
  Future<SavedGame?> getSavedGame() async => null;

  @override
  Future<void> setSavedGame(SavedGame? game) async {
    throw Exception('simulated disk failure');
  }
}

class _FakeGameHistoryDao extends GameHistoryDao {
  final List<GameRecord> records = [];

  @override
  Future<int> insert(GameRecord record) async {
    records.add(record);
    return records.length;
  }

  @override
  Future<List<GameRecord>> getAll() async => records;

  @override
  Future<int?> getBestTime(Difficulty difficulty) async => null;

  @override
  Future<void> deleteAll() async => records.clear();

  @override
  Future<int> countWins({
    List<Difficulty>? difficulties,
    bool flawlessOnly = false,
  }) async => records
      .where((r) => r.won)
      .where((r) => !flawlessOnly || r.mistakes == 0)
      .where((r) => difficulties == null || difficulties.contains(r.difficulty))
      .length;

  @override
  Future<int> countGames() async => records.length;

  /// XP filled in after saving, by record id (ids are 1-based positions).
  final Map<int, int> xpById = {};

  @override
  Future<void> updateXp(int id, int xp) async => xpById[id] = xp;

  @override
  Future<GameRecord?> getById(int id) async =>
      id >= 1 && id <= records.length ? records[id - 1] : null;
}

GameController _buildController({_FakeAdProvider? adProvider}) {
  final dao = _FakeGameHistoryDao();
  return GameController(
    gameRepository: GameRepository(dao: dao, store: _FakeSettingsStore()),
    statsRepository: StatsRepository(dao: dao),
    soundService: _FakeSoundPlayer(),
    adProvider: adProvider ?? _FakeAdProvider(),
  );
}

SavedGame _savedGame({
  required List<List<int>> solution,
  List<List<int>>? grid,
  Map<int, Set<int>> notes = const {},
}) {
  final emptyGrid = grid ?? List.generate(9, (_) => List<int>.filled(9, 0));
  final emptyPuzzle = List.generate(9, (_) => List<int>.filled(9, 0));
  return SavedGame(
    currentGrid: emptyGrid,
    puzzle: emptyPuzzle,
    solution: solution,
    difficulty: Difficulty.easy,
    elapsedSeconds: 0,
    livesLeft: 3,
    hintsLeft: 3,
    notes: notes,
  );
}

void main() {
  test('undo restores notes cleared from the cell that was filled', () async {
    final solution = List.generate(9, (_) => List<int>.filled(9, 0));
    solution[0] = [1, 2, 3, 4, 5, 6, 7, 8, 9];

    final controller = _buildController();
    await controller.resumeGame(
      _savedGame(
        solution: solution,
        notes: {
          0: {4, 5},
        },
      ),
    );

    controller.selectCell(0, 0);
    controller.enterNumber(1); // correct placement clears (0,0)'s own notes

    expect(controller.state.currentGrid[0][0], 1);
    expect(controller.state.notes.containsKey(0), isFalse);

    controller.undo();

    expect(controller.state.currentGrid[0][0], 0);
    expect(controller.state.notes[0], {4, 5});

    controller.dispose();
  });

  test(
    'undo restores peer notes cleared by a confirmed-correct placement',
    () async {
      final solution = List.generate(9, (_) => List<int>.filled(9, 0));
      solution[0] = [1, 2, 3, 4, 5, 6, 7, 8, 9];

      final controller = _buildController();
      // Cell (0,1) is in the same row as (0,0) and has "1" as a candidate.
      await controller.resumeGame(
        _savedGame(
          solution: solution,
          notes: {
            1: {1, 2},
          },
        ),
      );

      controller.selectCell(0, 0);
      controller.enterNumber(1); // clears "1" from row/col/box peers' notes

      expect(controller.state.notes[1], {2});

      controller.undo();

      expect(controller.state.notes[1], {1, 2});

      controller.dispose();
    },
  );

  test(
    'undo restores mistake-cell tracking from before the undone move',
    () async {
      final solution = List.generate(9, (_) => List<int>.filled(9, 0));
      solution[0][0] = 5;

      final controller = _buildController();
      await controller.resumeGame(_savedGame(solution: solution));

      controller.selectCell(0, 0);
      controller.enterNumber(3); // wrong answer

      expect(controller.state.mistakeCells.contains(0), isTrue);

      controller.undo();

      expect(controller.state.mistakeCells.contains(0), isFalse);

      controller.dispose();
    },
  );

  test(
    'a failed background save during play does not throw unhandled',
    () async {
      final dao = _FakeGameHistoryDao();
      final controller = GameController(
        gameRepository: GameRepository(
          dao: dao,
          store: _ThrowingSettingsStore(),
        ),
        statsRepository: StatsRepository(dao: dao),
        soundService: _FakeSoundPlayer(),
      );

      // Two unsolved cells so this move doesn't complete the grid (which
      // would route through _onGameOver's own try/catch instead of
      // _persistGame()'s).
      final solution = List.generate(9, (_) => List<int>.filled(9, 0));
      solution[0][0] = 5;
      solution[0][1] = 9;
      await controller.resumeGame(_savedGame(solution: solution));

      controller.selectCell(0, 0);
      controller.enterNumber(5); // triggers _persistGame(), which now fails

      // Give the rejected save future a chance to surface if it were ever
      // left unhandled.
      await Future<void>.delayed(Duration.zero);

      controller.dispose();
    },
  );

  test(
    'losing the last life enters outOfLives, not lost, and does not save a record yet',
    () async {
      final solution = List.generate(9, (_) => List<int>.filled(9, 0));
      solution[0] = [1, 2, 3, 4, 5, 6, 7, 8, 9];

      final dao = _FakeGameHistoryDao();
      final controller = GameController(
        gameRepository: GameRepository(dao: dao, store: _FakeSettingsStore()),
        statsRepository: StatsRepository(dao: dao),
        soundService: _FakeSoundPlayer(),
        adProvider: _FakeAdProvider(),
      );
      final saved = _savedGame(solution: solution);
      await controller.resumeGame(
        SavedGame(
          currentGrid: saved.currentGrid,
          puzzle: saved.puzzle,
          solution: saved.solution,
          difficulty: saved.difficulty,
          elapsedSeconds: saved.elapsedSeconds,
          livesLeft: 1,
          hintsLeft: saved.hintsLeft,
          notes: saved.notes,
        ),
      );

      controller.selectCell(0, 0);
      controller.enterNumber(9); // wrong — solution[0][0] is 1

      expect(controller.state.phase, GamePhase.outOfLives);
      expect(controller.state.livesLeft, 0);
      expect(dao.records, isEmpty);
    },
  );

  test(
    'requestRevive with a successful ad restores one life and resumes play',
    () async {
      final solution = List.generate(9, (_) => List<int>.filled(9, 0));
      solution[0] = [1, 2, 3, 4, 5, 6, 7, 8, 9];

      final ads = _FakeAdProvider()..nextShowResult = true;
      final dao = _FakeGameHistoryDao();
      final controller = GameController(
        gameRepository: GameRepository(dao: dao, store: _FakeSettingsStore()),
        statsRepository: StatsRepository(dao: dao),
        soundService: _FakeSoundPlayer(),
        adProvider: ads,
      );
      final saved = _savedGame(solution: solution);
      await controller.resumeGame(
        SavedGame(
          currentGrid: saved.currentGrid,
          puzzle: saved.puzzle,
          solution: saved.solution,
          difficulty: saved.difficulty,
          elapsedSeconds: saved.elapsedSeconds,
          livesLeft: 1,
          hintsLeft: saved.hintsLeft,
          notes: saved.notes,
        ),
      );

      controller.selectCell(0, 0);
      controller.enterNumber(9); // wrong — drops to 0 lives, enters outOfLives
      expect(controller.state.phase, GamePhase.outOfLives);

      final revived = await controller.requestRevive();

      expect(revived, isTrue);
      expect(controller.state.phase, GamePhase.playing);
      expect(controller.state.livesLeft, 1);
      expect(ads.showCalls, 1);
      expect(dao.records, isEmpty);
    },
  );

  test('requestRevive with a failed/declined ad finalizes the loss', () async {
    final solution = List.generate(9, (_) => List<int>.filled(9, 0));
    solution[0] = [1, 2, 3, 4, 5, 6, 7, 8, 9];

    final ads = _FakeAdProvider()..nextShowResult = false;
    final dao = _FakeGameHistoryDao();
    final controller = GameController(
      gameRepository: GameRepository(dao: dao, store: _FakeSettingsStore()),
      statsRepository: StatsRepository(dao: dao),
      soundService: _FakeSoundPlayer(),
      adProvider: ads,
    );
    final saved = _savedGame(solution: solution);
    await controller.resumeGame(
      SavedGame(
        currentGrid: saved.currentGrid,
        puzzle: saved.puzzle,
        solution: saved.solution,
        difficulty: saved.difficulty,
        elapsedSeconds: saved.elapsedSeconds,
        livesLeft: 1,
        hintsLeft: saved.hintsLeft,
        notes: saved.notes,
      ),
    );

    controller.selectCell(0, 0);
    controller.enterNumber(9); // drops to 0 lives, enters outOfLives

    final revived = await controller.requestRevive();
    await Future<void>.delayed(
      Duration.zero,
    ); // let _onGameOver's awaits settle

    expect(revived, isFalse);
    expect(controller.state.phase, GamePhase.lost);
    expect(dao.records, hasLength(1));
    expect(dao.records.single.won, isFalse);
  });

  test('declineRevive finalizes the loss without showing an ad', () async {
    final solution = List.generate(9, (_) => List<int>.filled(9, 0));
    solution[0] = [1, 2, 3, 4, 5, 6, 7, 8, 9];

    final ads = _FakeAdProvider();
    final dao = _FakeGameHistoryDao();
    final controller = GameController(
      gameRepository: GameRepository(dao: dao, store: _FakeSettingsStore()),
      statsRepository: StatsRepository(dao: dao),
      soundService: _FakeSoundPlayer(),
      adProvider: ads,
    );
    final saved = _savedGame(solution: solution);
    await controller.resumeGame(
      SavedGame(
        currentGrid: saved.currentGrid,
        puzzle: saved.puzzle,
        solution: saved.solution,
        difficulty: saved.difficulty,
        elapsedSeconds: saved.elapsedSeconds,
        livesLeft: 1,
        hintsLeft: saved.hintsLeft,
        notes: saved.notes,
      ),
    );

    controller.selectCell(0, 0);
    controller.enterNumber(9); // drops to 0 lives, enters outOfLives

    controller.declineRevive();
    await Future<void>.delayed(Duration.zero);

    expect(controller.state.phase, GamePhase.lost);
    expect(ads.showCalls, 0);
    expect(dao.records, hasLength(1));
  });

  test('Zen: mistakes never cost lives or end the game', () async {
    final solution = List.generate(9, (_) => List<int>.filled(9, 0));
    solution[0] = [1, 2, 3, 4, 5, 6, 7, 8, 9];

    final controller = _buildController();
    final saved = _savedGame(solution: solution);
    await controller.resumeGame(
      SavedGame(
        currentGrid: saved.currentGrid,
        puzzle: saved.puzzle,
        solution: saved.solution,
        difficulty: saved.difficulty,
        elapsedSeconds: 0,
        livesLeft: 1,
        hintsLeft: 3,
        mode: GameMode.zen,
      ),
    );

    controller.selectCell(0, 0);
    controller.enterNumber(9);
    controller.enterNumber(8);

    expect(controller.state.phase, GamePhase.playing);
    expect(controller.state.livesLeft, 1);
    expect(controller.state.isMistake(0, 0), isTrue);
    controller.dispose();
  });

  test(
    'Time Attack: a mistake adds the penalty instead of costing a life',
    () async {
      final solution = List.generate(9, (_) => List<int>.filled(9, 0));
      solution[0] = [1, 2, 3, 4, 5, 6, 7, 8, 9];

      final controller = _buildController();
      final saved = _savedGame(solution: solution);
      await controller.resumeGame(
        SavedGame(
          currentGrid: saved.currentGrid,
          puzzle: saved.puzzle,
          solution: saved.solution,
          difficulty: saved.difficulty,
          elapsedSeconds: 100,
          livesLeft: 1,
          hintsLeft: 3,
          mode: GameMode.timeAttack,
        ),
      );

      controller.selectCell(0, 0);
      controller.enterNumber(9);

      expect(controller.state.phase, GamePhase.playing);
      expect(controller.state.livesLeft, 1);
      expect(
        controller.state.elapsedSeconds,
        100 + TimeAttackRules.mistakePenaltySeconds,
      );
      controller.dispose();
    },
  );

  test('Time Attack: a mistake in the last seconds ends the run', () async {
    final solution = List.generate(9, (_) => List<int>.filled(9, 0));
    solution[0] = [1, 2, 3, 4, 5, 6, 7, 8, 9];

    final controller = _buildController();
    GameOutcome? outcome;
    controller.onGameOver = (o) => outcome = o;
    final saved = _savedGame(solution: solution);
    await controller.resumeGame(
      SavedGame(
        currentGrid: saved.currentGrid,
        puzzle: saved.puzzle,
        solution: saved.solution,
        difficulty: saved.difficulty,
        elapsedSeconds: TimeAttackRules.durationSeconds - 5,
        livesLeft: 1,
        hintsLeft: 3,
        mode: GameMode.timeAttack,
      ),
    );

    controller.selectCell(0, 0);
    controller.enterNumber(9);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(controller.state.phase, GamePhase.lost);
    expect(outcome?.mode, GameMode.timeAttack);
  });

  test(
    'Daily win saves the day, reports the streak and announces unlocks once',
    () async {
      final todayKey = DailyChallenge.keyFor();
      final yesterdayKey = DailyChallenge.keyFor(
        DateTime.now().subtract(const Duration(days: 1)),
      );
      SharedPreferences.setMockInitialValues({
        'daily_completed_dates': ['2000-01-01', '2000-01-02', yesterdayKey],
      });

      final solution = List.generate(9, (_) => List<int>.filled(9, 0));
      solution[0] = [1, 2, 3, 4, 5, 6, 7, 8, 9];
      final grid = List.generate(9, (r) => List<int>.from(solution[r]));
      grid[0][8] = 0; // one move from solved

      final dao = _FakeGameHistoryDao();
      final controller = GameController(
        gameRepository: GameRepository(dao: dao, store: _FakeSettingsStore()),
        statsRepository: StatsRepository(dao: dao),
        progressRepository: ProgressRepository(dao: dao),
        soundService: _FakeSoundPlayer(),
        adProvider: _FakeAdProvider(),
      );
      GameOutcome? outcome;
      controller.onGameOver = (o) => outcome = o;

      await controller.resumeGame(
        SavedGame(
          currentGrid: grid,
          puzzle: List.generate(9, (_) => List<int>.filled(9, 0)),
          solution: solution,
          difficulty: Difficulty.hard,
          elapsedSeconds: 300,
          livesLeft: 3,
          hintsLeft: 2,
          mode: GameMode.daily,
          dailyKey: todayKey,
        ),
      );
      controller.selectCell(0, 8);
      controller.enterNumber(9);
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(outcome, isNotNull);
      expect(outcome!.won, isTrue);
      expect(outcome!.mode, GameMode.daily);
      expect(outcome!.streak, 2); // yesterday + today
      expect(dao.records.single.won, isTrue); // daily wins count in history
      expect(
        (await ProgressStore().getDailyCompleted()).contains(todayKey),
        isTrue,
      );
      // A Hard win unlocks Inferno, announced exactly once.
      expect(outcome!.unlocked.map((t) => t.id), contains('inferno'));
      expect(await ProgressRepository(dao: dao).claimNewUnlocks(), isEmpty);

      // XP: Hard win 110 + flawless 55 + no hints 28 + speedy 28
      //     + daily 50 + 2-day streak 10.
      expect(outcome!.xp, isNotNull);
      expect(outcome!.xp!.award.total, 281);
      expect(outcome!.xp!.totalXp, 281);
      expect(outcome!.xp!.rankUp, isNull); // still under Apprentice (300)

      // Badges: first win, flawless, no hints, hard win, first daily…
      final ids = outcome!.badges.map((b) => b.achievement.id);
      expect(
        ids,
        containsAll([
          'solver',
          'flawless',
          'pure_logic',
          'hard_hitter',
          'daily',
        ]),
      );
      // …each announced exactly once.
      expect(
        await ProgressRepository(dao: dao).claimNewAchievements(),
        isEmpty,
      );

      // History keeps the game's details and final board for the detail page.
      final saved = dao.records.single;
      expect(saved.mode, GameMode.daily);
      expect(saved.hintsUsed, 0);
      expect(saved.hasBoard, isTrue);
      expect(saved.finalGrid![0], solution[0]);
      expect(dao.xpById[1], 281);
    },
  );

  test('SavedGame keeps mode and daily date through JSON', () {
    final saved = SavedGame(
      currentGrid: List.generate(9, (_) => List<int>.filled(9, 0)),
      puzzle: List.generate(9, (_) => List<int>.filled(9, 0)),
      solution: List.generate(9, (_) => List<int>.filled(9, 0)),
      difficulty: Difficulty.medium,
      elapsedSeconds: 42,
      livesLeft: 2,
      hintsLeft: 1,
      mode: GameMode.daily,
      dailyKey: '2026-11-29',
    );
    final back = SavedGame.fromJsonString(saved.toJsonString());
    expect(back.mode, GameMode.daily);
    expect(back.dailyKey, '2026-11-29');

    // Saves from before modes existed still load as Classic.
    final legacy = saved.toJson()
      ..remove('mode')
      ..remove('dailyKey');
    expect(SavedGame.fromJson(legacy).mode, GameMode.classic);
  });

  test(
    'requestRevive and declineRevive are no-ops outside outOfLives',
    () async {
      final controller = _buildController();
      await controller.resumeGame(
        _savedGame(solution: List.generate(9, (_) => List<int>.filled(9, 0))),
      );

      final revived = await controller.requestRevive();

      expect(revived, isFalse);
      expect(controller.state.phase, GamePhase.playing);

      controller.declineRevive();
      expect(controller.state.phase, GamePhase.playing);
    },
  );
}
