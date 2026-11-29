import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sudoku/shared/widgets/nova_page.dart';
import 'package:sudoku/core/progression/achievements.dart';
import 'package:sudoku/core/progression/ranks.dart';
import 'package:sudoku/core/providers/progress_providers.dart';
import 'package:sudoku/core/services/sound_service.dart';
import 'package:sudoku/core/theme/app_colors.dart';
import 'package:sudoku/data/models/player_progress.dart';
import 'package:sudoku/shared/widgets/badge_medal.dart';

/// The trophy room: your rank and XP on top, every badge below.
class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final progress =
        ref.watch(progressProvider).valueOrNull ?? const PlayerProgress();
    final animate = !MediaQuery.disableAnimationsOf(context);

    Widget enter(Widget child, int step) => animate
        ? child
              .animate(delay: (step * 40).ms)
              .fadeIn(duration: 260.ms)
              .slideY(
                begin: 0.06,
                end: 0,
                duration: 260.ms,
                curve: Curves.easeOut,
              )
        : child;

    return NovaPage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            tooltip: 'Back',
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: colors.textSecondary,
            ),
            onPressed: () {
              SoundService().playTap();
              context.canPop() ? context.pop() : context.go('/');
            },
          ),
          title: Text(
            'Trophy Room',
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          centerTitle: true,
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final perRow = constraints.maxWidth >= 600 ? 3 : 2;
            const gap = 10.0;
            const side = 20.0;
            final inner = constraints.maxWidth - side * 2;
            final tileWidth = (inner - gap * (perRow - 1)) / perRow;
            return ListView(
              padding: const EdgeInsets.fromLTRB(side, 8, side, 28),
              children: [
                enter(RankCard(xp: progress.xp), 0),
                const SizedBox(height: 14),
                enter(_RankLadder(xp: progress.xp), 1),
                const SizedBox(height: 26),
                enter(
                  Row(
                    children: [
                      Text(
                        'BADGES',
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.2,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${Achievements.earnedBadges(progress)} / ${Achievements.totalBadges}',
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  2,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final (i, a) in Achievements.all.indexed)
                      SizedBox(
                        width: tileWidth,
                        child: enter(
                          _AchievementTile(achievement: a, progress: progress),
                          3 + i,
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Big rank badge with XP progress to the next rank.
class RankCard extends StatelessWidget {
  final int xp;

  const RankCard({super.key, required this.xp});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final rank = Ranks.forXp(xp);
    final next = Ranks.next(rank);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: rank.color.withValues(alpha: 0.55),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(color: rank.color.withValues(alpha: 0.16), blurRadius: 20),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: rank.color.withValues(alpha: 0.14),
              border: Border.all(color: rank.color, width: 2),
              boxShadow: [
                BoxShadow(
                  color: rank.color.withValues(alpha: 0.45),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Icon(rank.icon, color: rank.color, size: 34),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RANK ${rank.index + 1}',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                  ),
                ),
                Text(
                  rank.name,
                  style: TextStyle(
                    color: rank.color,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                XpBar(xp: xp),
                const SizedBox(height: 6),
                Text(
                  next == null
                      ? '$xp XP · top rank reached'
                      : '$xp XP · ${next.minXp - xp} to ${next.name}',
                  style: TextStyle(color: colors.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Progress bar from the current rank to the next, in the rank's color.
class XpBar extends StatelessWidget {
  final int xp;
  final double height;

  const XpBar({super.key, required this.xp, this.height = 8});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final rank = Ranks.forXp(xp);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Stack(
        children: [
          Container(height: height, color: colors.surfaceVariant),
          FractionallySizedBox(
            widthFactor: Ranks.progress(xp),
            child: Container(
              height: height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [rank.color.withValues(alpha: 0.6), rank.color],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// All ranks in a row: reached ones lit, the current one ringed.
class _RankLadder extends StatelessWidget {
  final int xp;

  const _RankLadder({required this.xp});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final current = Ranks.forXp(xp);
    return Row(
      children: [
        for (final r in Ranks.all)
          Expanded(
            child: Tooltip(
              message: '${r.name} · ${r.minXp} XP',
              child: Column(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: r.index <= current.index
                          ? r.color.withValues(alpha: 0.16)
                          : colors.surfaceVariant,
                      border: Border.all(
                        color: r == current
                            ? r.color
                            : (r.index < current.index
                                  ? r.color.withValues(alpha: 0.5)
                                  : colors.border),
                        width: r == current ? 2 : 1,
                      ),
                    ),
                    child: Icon(
                      r.index <= current.index ? r.icon : Icons.lock_rounded,
                      size: 16,
                      color: r.index <= current.index
                          ? r.color
                          : colors.textDisabled,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    r.name,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: TextStyle(
                      color: r == current ? r.color : colors.textSecondary,
                      fontSize: 8.5,
                      fontWeight: r == current
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _AchievementTile extends StatelessWidget {
  final Achievement achievement;
  final PlayerProgress progress;

  const _AchievementTile({required this.achievement, required this.progress});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final a = achievement;
    final level = a.levelFor(progress);
    final value = a.value(progress);
    final maxed = level >= a.levels;
    final target = maxed ? a.thresholds.last : a.thresholds[level];
    final prevTarget = level == 0 ? 0 : a.thresholds[level - 1];
    final toNext = maxed
        ? 1.0
        : ((value - prevTarget) / (target - prevTarget)).clamp(0.0, 1.0);
    final medalColor = level == 0 ? null : BadgeTier.color(level, a.levels);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: medalColor?.withValues(alpha: 0.45) ?? colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BadgeMedal(
                icon: a.icon,
                color: medalColor,
                progress: maxed ? 0 : toNext.toDouble(),
                size: 52,
              ),
              const Spacer(),
              // One pip per tier, lit in its metal once earned.
              Row(
                children: [
                  for (var i = 1; i <= a.levels; i++)
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(left: 3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i <= level
                            ? BadgeTier.color(i, a.levels)
                            : colors.surfaceVariant,
                        border: Border.all(color: colors.border, width: 0.5),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            a.name,
            style: TextStyle(
              color: level > 0 ? colors.textPrimary : colors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            maxed ? 'Complete! ${a.goal(a.levels - 1)}' : a.goal(level),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 11.5,
              height: 1.3,
            ),
          ),
          // Speed Demon and Climber count tiers/ranks, not things you
          // collect, so "1 / 2" would mean nothing there.
          if (!maxed && a.id != 'speed' && a.id != 'climber') ...[
            const SizedBox(height: 6),
            Text(
              '${value.clamp(0, target)} / $target',
              style: TextStyle(
                color: colors.textDisabled,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
