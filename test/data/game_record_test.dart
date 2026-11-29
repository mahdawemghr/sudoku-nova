import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/data/models/difficulty.dart';
import 'package:sudoku/data/models/game_mode.dart';
import 'package:sudoku/data/models/game_record.dart';

void main() {
  List<List<int>> grid(int seed) =>
      List.generate(9, (r) => List.generate(9, (c) => (r * 9 + c + seed) % 10));

  test('boards and detail fields survive a save/load round trip', () {
    final record = GameRecord(
      id: 7,
      difficulty: Difficulty.hard,
      durationSeconds: 412,
      won: false,
      mistakes: 3,
      completedAt: DateTime(2026, 11, 29, 21, 5),
      mode: GameMode.daily,
      hintsUsed: 1,
      xp: 10,
      puzzle: grid(0),
      solution: grid(1),
      finalGrid: grid(2),
    );

    final back = GameRecord.fromMap(record.toMap());

    expect(back.mode, GameMode.daily);
    expect(back.hintsUsed, 1);
    expect(back.xp, 10);
    expect(back.puzzle, grid(0));
    expect(back.solution, grid(1));
    expect(back.finalGrid, grid(2));
    expect(back.hasBoard, isTrue);
  });

  test('rows saved before the update load with no board', () {
    final legacy = GameRecord.fromMap({
      'id': 1,
      'difficulty': 'easy',
      'duration_seconds': 120,
      'won': 1,
      'mistakes': 0,
      'completed_at': '2026-11-01T10:00:00.000',
    });

    expect(legacy.mode, GameMode.classic);
    expect(legacy.hintsUsed, isNull);
    expect(legacy.xp, isNull);
    expect(legacy.hasBoard, isFalse);
  });

  test('a malformed board string is ignored instead of crashing', () {
    expect(GameRecord.decodeGrid('123'), isNull);
    expect(GameRecord.decodeGrid(null), isNull);
  });
}
