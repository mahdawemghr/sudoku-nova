import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/services/daily_challenge.dart';
import 'package:sudoku/data/models/difficulty.dart';
import 'package:sudoku/engine/difficulty_rater.dart';
import 'package:sudoku/engine/sudoku_generator.dart';

void main() {
  final today = DateTime(2026, 11, 29, 15, 30); // a Sunday afternoon

  group('streaks', () {
    test('counts consecutive days ending today', () {
      final done = {'2026-11-27', '2026-11-28', '2026-11-29'};
      expect(DailyChallenge.currentStreak(done, today), 3);
    });

    test(
      'is still alive when only yesterday is done (today not played yet)',
      () {
        final done = {'2026-11-27', '2026-11-28'};
        expect(DailyChallenge.currentStreak(done, today), 2);
      },
    );

    test('resets after a missed day', () {
      final done = {'2026-11-25', '2026-11-26', '2026-11-29'};
      expect(DailyChallenge.currentStreak(done, today), 1);
      expect(DailyChallenge.currentStreak({'2026-11-26'}, today), 0);
    });

    test('works across month and DST boundaries', () {
      // EU daylight saving ended on 2026-10-25.
      final done = {'2026-10-24', '2026-10-25', '2026-10-26'};
      expect(DailyChallenge.bestStreak(done), 3);
      expect(DailyChallenge.bestStreak({'2026-10-31', '2026-11-01'}), 2);
    });

    test('best streak finds the longest run', () {
      final done = {'2026-11-01', '2026-11-02', '2026-11-03', '2026-11-10'};
      expect(DailyChallenge.bestStreak(done), 3);
      expect(DailyChallenge.bestStreak({}), 0);
    });
  });

  test('difficulty rotates through the week', () {
    expect(DailyChallenge.difficultyFor('2026-11-23'), Difficulty.easy); // Mon
    expect(
      DailyChallenge.difficultyFor('2026-11-25'),
      Difficulty.medium,
    ); // Wed
    expect(DailyChallenge.difficultyFor('2026-11-29'), Difficulty.hard); // Sun
  });

  test('the same seed always gives the same puzzle', () {
    final seed = DailyChallenge.seedFor('2026-11-29');
    final a = SudokuGenerator.generatePuzzle(
      EngineGivenDifficulty.easy,
      seed: seed,
    );
    final b = SudokuGenerator.generatePuzzleIsolate('easy:$seed');
    final other = SudokuGenerator.generatePuzzle(
      EngineGivenDifficulty.easy,
      seed: DailyChallenge.seedFor('2026-11-30'),
    );
    expect(b['puzzle'], a['puzzle']);
    expect(b['solution'], a['solution']);
    expect(other['puzzle'], isNot(a['puzzle']));
  });
}
