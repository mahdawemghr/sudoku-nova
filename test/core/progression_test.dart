import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/progression/achievements.dart';
import 'package:sudoku/core/progression/ranks.dart';
import 'package:sudoku/data/models/difficulty.dart';
import 'package:sudoku/data/models/game_mode.dart';
import 'package:sudoku/data/models/player_progress.dart';

void main() {
  group('ranks', () {
    test('start at Rookie and step up at each threshold', () {
      expect(Ranks.forXp(0).name, 'Rookie');
      expect(Ranks.forXp(299).name, 'Rookie');
      expect(Ranks.forXp(300).name, 'Apprentice');
      expect(Ranks.forXp(99999).name, 'Legend');
    });

    test('progress runs 0 → 1 between ranks and stays 1 at the top', () {
      expect(Ranks.progress(300), 0);
      expect(Ranks.progress(550), closeTo(0.5, 0.001)); // 300 → 800
      expect(Ranks.progress(20000), 1);
    });
  });

  group('XP', () {
    XpAward win({
      GameMode mode = GameMode.classic,
      Difficulty d = Difficulty.hard,
      int seconds = 9999,
      int mistakes = 2,
      int hints = 1,
      int streak = 0,
    }) => XpRules.forGame(
      mode: mode,
      difficulty: d,
      won: true,
      durationSeconds: seconds,
      mistakes: mistakes,
      hintsUsed: hints,
      streak: streak,
    );

    test('a plain win pays the difficulty base', () {
      expect(win().total, 110);
      expect(win(d: Difficulty.easy).total, 40);
    });

    test('flawless, no hints and speed each add a bonus', () {
      final perfect = win(seconds: 60, mistakes: 0, hints: 0);
      expect(perfect.total, 110 + 55 + 28 + 28);
      expect(
        perfect.lines.map((l) => l.$1),
        containsAll(['Flawless', 'No hints', 'Speedy']),
      );
    });

    test('daily adds a bonus that grows with the streak, capped', () {
      expect(win(mode: GameMode.daily, streak: 4).total, 110 + 50 + 20);
      expect(win(mode: GameMode.daily, streak: 40).total, 110 + 50 + 50);
    });

    test('zen pays half, losses pay a little, Time Attack pays per puzzle', () {
      expect(win(mode: GameMode.zen, mistakes: 0, hints: 0).total, 55);
      final loss = XpRules.forGame(
        mode: GameMode.classic,
        difficulty: Difficulty.hard,
        won: false,
        durationSeconds: 100,
        mistakes: 3,
        hintsUsed: 0,
      );
      expect(loss.total, XpRules.lossXp);
      final run = XpRules.forGame(
        mode: GameMode.timeAttack,
        difficulty: Difficulty.easy,
        won: true,
        durationSeconds: 600,
        mistakes: 0,
        hintsUsed: 0,
        solved: 4,
      );
      expect(run.total, 4 * XpRules.timeAttackXpPerPuzzle);
    });
  });

  group('achievements', () {
    Achievement byId(String id) => Achievements.byId(id)!;

    test('level counts the thresholds reached', () {
      final solver = byId('solver'); // 1 / 10 / 50 wins
      expect(solver.levelFor(const PlayerProgress()), 0);
      expect(solver.levelFor(const PlayerProgress(wins: 1)), 1);
      expect(solver.levelFor(const PlayerProgress(wins: 49)), 2);
      expect(solver.levelFor(const PlayerProgress(wins: 50)), 3);
    });

    test('Speed Demon reads best times per difficulty', () {
      final speed = byId('speed');
      expect(
        speed.levelFor(
          const PlayerProgress(
            bestTimes: {
              Difficulty.easy: 170,
              Difficulty.medium: 500, // too slow for 6:00
            },
          ),
        ),
        1,
      );
    });

    test('single-tier badges are gold; three-tier go bronze → gold', () {
      expect(BadgeTier.color(1, 1), BadgeTier.gold);
      expect(BadgeTier.color(1, 3), BadgeTier.bronze);
      expect(BadgeTier.color(3, 3), BadgeTier.gold);
    });

    test('ids are unique and the badge total adds up', () {
      final ids = Achievements.all.map((a) => a.id).toSet();
      expect(ids.length, Achievements.all.length);
      expect(Achievements.totalBadges, 40);
    });
  });
}
