import 'package:go_router/go_router.dart';
import 'package:sudoku/core/progression/achievements.dart';
import 'package:sudoku/core/progression/ranks.dart';
import 'package:sudoku/core/theme/board_themes.dart';
import 'package:sudoku/data/models/game_mode.dart';

import '../../features/achievements/achievements_screen.dart';
import '../../features/difficulty/difficulty_screen.dart';
import '../../features/game/game_screen.dart';
import '../../features/history/game_detail_screen.dart';
import '../../features/history/history_screen.dart';
import '../../features/menu/menu_screen.dart';
import '../../features/result/result_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/themes/themes_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String menu = '/';
  static const String difficulty = '/difficulty';
  static const String game = '/game';
  static const String history = '/history';
  static const String result = '/result';
  static const String settings = '/settings';
  static const String achievements = '/achievements';
  static const String gameDetail = '/history/game';
  static const String themes = '/themes';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.menu,
  routes: [
    GoRoute(
      path: AppRoutes.menu,
      builder: (context, state) => const MenuScreen(),
    ),
    GoRoute(
      path: AppRoutes.difficulty,
      // ?mode=zen picks a difficulty for a Zen game instead of Classic.
      builder: (context, state) => DifficultyScreen(
        mode: GameMode.fromString(state.uri.queryParameters['mode']),
      ),
    ),
    GoRoute(
      path: AppRoutes.game,
      builder: (context, state) {
        final params = state.uri.queryParameters;
        return GameScreen(
          difficulty: params['difficulty'],
          resume: params['resume'] == 'true',
          mode: GameMode.fromString(params['mode']),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.history,
      builder: (context, state) => const HistoryScreen(),
    ),
    GoRoute(
      path: AppRoutes.gameDetail,
      builder: (context, state) => GameDetailScreen(
        id: int.tryParse(state.uri.queryParameters['id'] ?? '') ?? -1,
      ),
    ),
    GoRoute(
      path: AppRoutes.achievements,
      builder: (context, state) => const AchievementsScreen(),
    ),
    GoRoute(
      path: AppRoutes.themes,
      builder: (context, state) => const ThemesScreen(),
    ),
    GoRoute(
      path: AppRoutes.settings,
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: AppRoutes.result,
      builder: (context, state) {
        final params = state.uri.queryParameters;
        final won = params['won'] == 'true';
        final duration = int.tryParse(params['duration'] ?? '0') ?? 0;
        final difficulty = params['difficulty'];
        final isNewBest = params['isNewBest'] == 'true';
        return ResultScreen(
          won: won,
          duration: duration,
          difficulty: difficulty,
          isNewBest: isNewBest,
          mode: GameMode.fromString(params['mode']),
          solved: int.tryParse(params['solved'] ?? '') ?? 0,
          streak: int.tryParse(params['streak'] ?? '') ?? 0,
          unlocked: (params['unlocked'] ?? '')
              .split(',')
              .where((id) => id.isNotEmpty)
              .map(BoardThemes.byId)
              .toList(),
          xpTotal: int.tryParse(params['xpTotal'] ?? ''),
          xpLines: [
            for (final part in (params['xpLines'] ?? '').split('|'))
              if (part.contains('~'))
                (
                  part.substring(0, part.lastIndexOf('~')),
                  int.tryParse(part.substring(part.lastIndexOf('~') + 1)) ?? 0,
                ),
          ],
          rankUp: switch (int.tryParse(params['rankUp'] ?? '')) {
            final i? when i >= 0 && i < Ranks.all.length => Ranks.all[i],
            _ => null,
          },
          badges: [
            for (final part in (params['badges'] ?? '').split(','))
              if (Achievements.byId(part.split(':').first) case final a?)
                EarnedBadge(a, int.tryParse(part.split(':').last) ?? 1),
          ],
        );
      },
    ),
  ],
);
