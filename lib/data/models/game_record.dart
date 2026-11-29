import 'difficulty.dart';
import 'game_mode.dart';

class GameRecord {
  final int? id;
  final Difficulty difficulty;
  final int durationSeconds;
  final bool won;
  final int mistakes;
  final DateTime completedAt;

  // Detail fields — null for games saved before they existed.
  final GameMode mode;
  final int? hintsUsed;
  final int? xp;

  /// The starting puzzle (0 = empty), the solution, and the board as the
  /// game ended.
  final List<List<int>>? puzzle;
  final List<List<int>>? solution;
  final List<List<int>>? finalGrid;

  const GameRecord({
    this.id,
    required this.difficulty,
    required this.durationSeconds,
    required this.won,
    required this.mistakes,
    required this.completedAt,
    this.mode = GameMode.classic,
    this.hintsUsed,
    this.xp,
    this.puzzle,
    this.solution,
    this.finalGrid,
  });

  bool get hasBoard => puzzle != null && solution != null && finalGrid != null;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'difficulty': difficulty.label,
      'duration_seconds': durationSeconds,
      'won': won ? 1 : 0,
      'mistakes': mistakes,
      'completed_at': completedAt.toIso8601String(),
      'mode': mode.label,
      'hints_used': hintsUsed,
      'xp': xp,
      'puzzle': encodeGrid(puzzle),
      'solution': encodeGrid(solution),
      'final_grid': encodeGrid(finalGrid),
    };
  }

  factory GameRecord.fromMap(Map<String, dynamic> map) {
    return GameRecord(
      id: map['id'] as int?,
      difficulty: DifficultyExtension.fromString(map['difficulty'] as String),
      durationSeconds: map['duration_seconds'] as int,
      won: (map['won'] as int) == 1,
      mistakes: map['mistakes'] as int,
      completedAt: DateTime.parse(map['completed_at'] as String),
      mode: GameMode.fromString(map['mode'] as String?),
      hintsUsed: map['hints_used'] as int?,
      xp: map['xp'] as int?,
      puzzle: decodeGrid(map['puzzle'] as String?),
      solution: decodeGrid(map['solution'] as String?),
      finalGrid: decodeGrid(map['final_grid'] as String?),
    );
  }

  /// A 9×9 grid as 81 digits, row by row.
  static String? encodeGrid(List<List<int>>? grid) =>
      grid?.expand((row) => row).join();

  static List<List<int>>? decodeGrid(String? s) {
    if (s == null || s.length != 81) return null;
    return List.generate(
      9,
      (r) => List.generate(9, (c) => int.parse(s[r * 9 + c])),
    );
  }
}
