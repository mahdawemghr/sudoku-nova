import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sudoku/core/providers/progress_providers.dart';
import 'package:sudoku/core/services/daily_challenge.dart';
import 'package:sudoku/core/services/sound_service.dart';
import 'package:sudoku/data/models/game_mode.dart';
import 'package:sudoku/features/menu/widgets/daily_card.dart';
import 'package:sudoku/features/menu/widgets/mode_tile.dart';
import 'package:sudoku/features/menu/widgets/rank_strip.dart';
import 'package:sudoku/data/models/player_progress.dart';
import 'package:sudoku/core/theme/app_colors.dart';
import 'package:sudoku/data/models/difficulty.dart';
import 'package:sudoku/data/models/saved_game.dart';
import 'package:sudoku/data/repositories/game_repository.dart';
import 'package:sudoku/data/repositories/stats_repository.dart';
import 'package:sudoku/features/menu/widgets/best_scores_panel.dart';
import 'package:sudoku/features/menu/widgets/hero_card.dart';
import 'package:sudoku/shared/widgets/nova_page.dart';

final bestTimesProvider = FutureProvider.autoDispose<Map<Difficulty, int?>>((
  ref,
) async {
  return StatsRepository().getAllBestTimes();
});

final savedGameProvider = FutureProvider.autoDispose<SavedGame?>((ref) async {
  return GameRepository().loadCurrentGame();
});

class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bestTimesAsync = ref.watch(bestTimesProvider);
    final saved = ref.watch(savedGameProvider).valueOrNull;
    final progress = ref.watch(progressProvider).valueOrNull;
    final colors = context.appColors;
    final animate = !MediaQuery.disableAnimationsOf(context);

    // Entrance: ease-out fade + short slide, staggered 50 ms, first build only.
    Widget enter(Widget child, int step) {
      if (!animate) return child;
      return child
          .animate(delay: (step * 50).ms)
          .fadeIn(duration: 260.ms, curve: Curves.easeOut)
          .slideY(begin: 0.06, end: 0, duration: 260.ms, curve: Curves.easeOut);
    }

    return NovaPage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: NovaContent(
                      child: Padding(
                        // Bottom padding leaves room for the floating dock.
                        padding: const EdgeInsets.fromLTRB(22, 24, 22, 120),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            enter(const _Header(), 0),
                            const SizedBox(height: 18),
                            enter(
                              RankStrip(
                                progress: progress ?? const PlayerProgress(),
                                onTap: () => context.push('/achievements'),
                              ),
                              0,
                            ),
                            const SizedBox(height: 18),
                            enter(
                              HeroCard(
                                resumeDifficulty: saved?.difficulty,
                                onTap: () => saved == null
                                    ? context.push('/difficulty')
                                    : context.go('/game?resume=true'),
                              ),
                              1,
                            ),
                            if (saved != null)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () {
                                    SoundService().playTap();
                                    context.push('/difficulty');
                                  },
                                  child: Text(
                                    'Start a new game',
                                    style: TextStyle(
                                      color: colors.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                            else
                              const SizedBox(height: 8),
                            const SizedBox(height: 8),
                            enter(
                              DailyCard(
                                streak: progress?.currentStreak ?? 0,
                                doneToday: progress?.dailyDoneToday ?? false,
                                // Resume today's daily if it's the paused game,
                                // instead of restarting it from scratch.
                                onTap: () => context.go(
                                  saved?.mode == GameMode.daily &&
                                          saved?.dailyKey ==
                                              DailyChallenge.keyFor()
                                      ? '/game?resume=true'
                                      : '/game?mode=daily',
                                ),
                              ),
                              2,
                            ),
                            const SizedBox(height: 28),
                            enter(const _SectionLabel('MORE WAYS TO PLAY'), 3),
                            const SizedBox(height: 12),
                            enter(
                              IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: ModeTile(
                                        icon: Icons.bolt_rounded,
                                        title: 'Time Attack',
                                        subtitle:
                                            (progress?.timeAttackBest ?? 0) > 0
                                            ? 'Record: ${progress!.timeAttackBest} solved'
                                            : '10 minutes, max puzzles',
                                        color: kStreakOrange,
                                        onTap: () =>
                                            context.go('/game?mode=timeAttack'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ModeTile(
                                        icon: Icons.spa_rounded,
                                        title: 'Zen',
                                        subtitle: 'No timer, no lives',
                                        color: colors.secondaryNeon,
                                        onTap: () => context.push(
                                          '/difficulty?mode=zen',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              4,
                            ),
                            const SizedBox(height: 28),
                            enter(const _SectionLabel('BEST TIMES'), 5),
                            const SizedBox(height: 12),
                            enter(
                              bestTimesAsync.when(
                                loading: () => const SizedBox(height: 4 * 46),
                                error: (e, s) => Text(
                                  'Could not load best times',
                                  style: TextStyle(color: colors.textSecondary),
                                ),
                                data: (times) =>
                                    BestScoresPanel(bestTimes: times),
                              ),
                              6,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // Floating glass dock, always within thumb reach.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
                    child: NovaContent(
                      maxWidth: 420,
                      child: enter(
                        _Dock(
                          items: [
                            _DockItem(
                              Icons.history_rounded,
                              'History',
                              () => context.push('/history'),
                            ),
                            _DockItem(
                              Icons.emoji_events_rounded,
                              'Trophies',
                              () => context.push('/achievements'),
                            ),
                            _DockItem(
                              Icons.settings_rounded,
                              'Settings',
                              () => context.push('/settings'),
                            ),
                          ],
                        ),
                        7,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  static String _greeting(int hour) {
    if (hour < 5) return 'Up late? Perfect puzzle hours.';
    if (hour < 12) return 'Good morning — fresh mind, fresh grid.';
    if (hour < 18) return 'Good afternoon — time for a puzzle.';
    return 'Good evening — unwind with a puzzle.';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const _LogoMark(),
            const SizedBox(width: 14),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'SUDOKU ',
                        style: TextStyle(color: colors.textPrimary),
                      ),
                      TextSpan(
                        text: 'NOVA',
                        style: TextStyle(
                          color: colors.primaryNeon,
                          shadows: [
                            Shadow(
                              color: colors.primaryNeon.withValues(alpha: 0.6),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  style: const TextStyle(
                    fontSize: 34,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          _greeting(DateTime.now().hour),
          style: TextStyle(color: colors.textSecondary, fontSize: 14),
        ),
      ],
    );
  }
}

/// App mark: a glowing 3×3 Sudoku box with a few "filled" cells.
class _LogoMark extends StatelessWidget {
  const _LogoMark();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    const lit = {0, 4, 8, 2};
    return Container(
      width: 48,
      height: 48,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.primaryNeon, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: colors.primaryNeon.withValues(alpha: 0.45),
            blurRadius: 16,
          ),
        ],
      ),
      child: GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 2.5,
        crossAxisSpacing: 2.5,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          for (var i = 0; i < 9; i++)
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2.5),
                color: lit.contains(i)
                    ? (i == 4 ? colors.accentPurple : colors.primaryNeon)
                    : colors.primaryNeon.withValues(alpha: 0.15),
              ),
            ),
        ],
      ),
    );
  }
}

class _DockItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _DockItem(this.icon, this.label, this.onTap);
}

/// Frosted-glass bar floating over the bottom of the menu.
class _Dock extends StatelessWidget {
  final List<_DockItem> items;

  const _Dock({required this.items});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 66,
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              for (final item in items)
                Expanded(
                  child: Semantics(
                    button: true,
                    label: item.label,
                    excludeSemantics: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        SoundService().playTap();
                        item.onTap();
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            item.icon,
                            color: colors.textSecondary,
                            size: 22,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.label,
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: context.appColors.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.2,
      ),
    );
  }
}
