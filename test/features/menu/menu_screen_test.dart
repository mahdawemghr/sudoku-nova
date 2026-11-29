import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/providers/progress_providers.dart';
import 'package:sudoku/core/services/daily_challenge.dart';
import 'package:sudoku/core/theme/app_theme.dart';
import 'package:sudoku/data/models/player_progress.dart';
import 'package:sudoku/data/models/difficulty.dart';
import 'package:sudoku/features/menu/menu_screen.dart';

Widget _buildMenu() {
  return ProviderScope(
    overrides: [
      bestTimesProvider.overrideWith(
        (ref) async => {
          Difficulty.easy: 125,
          Difficulty.medium: null,
          Difficulty.hard: null,
          Difficulty.impossible: null,
        },
      ),
      savedGameProvider.overrideWith((ref) async => null),
      progressProvider.overrideWith(
        (ref) async => PlayerProgress(
          dailyCompleted: {DailyChallenge.keyFor()},
          timeAttackBest: 4,
          wins: 12,
          xp: 950,
        ),
      ),
    ],
    child: MaterialApp(theme: AppTheme.darkTheme, home: const MenuScreen()),
  );
}

void main() {
  for (final size in const [Size(320, 568), Size(411, 891)]) {
    testWidgets('menu renders without overflow at ${size.width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_buildMenu());
      // The hero card's glow loops forever, so pumpAndSettle would never return.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(tester.takeException(), isNull);
      expect(find.text('Play'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('02:05'), findsOneWidget);
      expect(find.text('DAILY CHALLENGE'), findsOneWidget);
      expect(find.text('Time Attack'), findsOneWidget);
      expect(find.text('Record: 4 solved'), findsOneWidget);
      expect(find.text('Solver'), findsOneWidget); // 950 XP rank
      expect(find.text('950 XP'), findsOneWidget);
    });
  }
}
