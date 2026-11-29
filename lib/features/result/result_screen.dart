import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sudoku/shared/widgets/nova_page.dart';
import 'package:sudoku/core/providers/progress_providers.dart';
import 'package:sudoku/features/settings/widgets/board_theme_picker.dart'
    show ThemeScene;
import 'package:sudoku/core/progression/achievements.dart';
import 'package:sudoku/core/progression/ranks.dart';
import 'package:sudoku/core/services/sound_service.dart';
import 'package:sudoku/shared/widgets/badge_medal.dart';
import 'package:sudoku/features/achievements/achievements_screen.dart'
    show XpBar;
import 'package:sudoku/core/theme/app_colors.dart';
import 'package:sudoku/core/theme/board_themes.dart';
import 'package:sudoku/core/utils/duration_formatter.dart';
import 'package:sudoku/data/models/game_mode.dart';

class ResultScreen extends StatelessWidget {
  final bool won;
  final int duration;
  final String? difficulty;
  final bool isNewBest;
  final GameMode mode;

  /// Time Attack: puzzles solved in the run.
  final int solved;

  /// Daily Challenge: streak after this win (0 = none to show).
  final int streak;

  /// Board themes this game unlocked.
  final List<BoardTheme> unlocked;

  /// Player's XP after this game; null if progression wasn't recorded.
  final int? xpTotal;

  /// How this game's XP adds up, e.g. [("Hard win", 110), ("Flawless", 55)].
  final List<XpLine> xpLines;

  /// The rank this game promoted the player to, if any.
  final Rank? rankUp;

  /// Achievement levels reached by this game.
  final List<EarnedBadge> badges;

  const ResultScreen({
    super.key,
    required this.won,
    required this.duration,
    this.difficulty,
    required this.isNewBest,
    this.mode = GameMode.classic,
    this.solved = 0,
    this.streak = 0,
    this.unlocked = const [],
    this.xpTotal,
    this.xpLines = const [],
    this.rankUp,
    this.badges = const [],
  });

  String get _headline {
    switch (mode) {
      case GameMode.timeAttack:
        return "Time's Up!";
      case GameMode.daily:
        return won ? 'Daily Complete!' : 'Game Over';
      case GameMode.classic:
      case GameMode.zen:
        return won ? 'Puzzle Solved!' : 'Game Over';
    }
  }

  String get _subtitle {
    final d = (difficulty ?? '').toUpperCase();
    switch (mode) {
      case GameMode.classic:
        return d;
      case GameMode.daily:
        return 'DAILY CHALLENGE · $d';
      case GameMode.timeAttack:
        return 'TIME ATTACK';
      case GameMode.zen:
        return 'ZEN · $d';
    }
  }

  IconData get _icon {
    if (mode == GameMode.timeAttack) return Icons.hourglass_bottom_rounded;
    if (mode == GameMode.daily && won) return Icons.calendar_month_rounded;
    if (mode == GameMode.zen && won) return Icons.spa_rounded;
    return won
        ? Icons.emoji_events_rounded
        : Icons.sentiment_dissatisfied_rounded;
  }

  /// Where the main button goes, and what it says.
  (String label, String route) get _primaryAction {
    final d = difficulty ?? 'easy';
    switch (mode) {
      case GameMode.classic:
        return ('PLAY AGAIN', '/game?difficulty=$d');
      case GameMode.daily:
        // The daily puzzle can be retried until it's solved; after that,
        // send the player to a regular game.
        return won
            ? ('NEW GAME', '/difficulty')
            : ('TRY AGAIN', '/game?mode=daily');
      case GameMode.timeAttack:
        return ('NEW RUN', '/game?mode=timeAttack');
      case GameMode.zen:
        return ('PLAY AGAIN', '/game?difficulty=$d&mode=zen');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final accentColor = mode == GameMode.timeAttack
        ? colors.primaryNeon
        : (won ? colors.secondaryNeon : colors.errorRed);

    return NovaPage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          // Scrollable so short/landscape windows never overflow, while
          // IntrinsicHeight + Spacer still pins the buttons to the bottom
          // whenever there is enough room.
          // On wide windows the side padding grows so content stays ~440px wide.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final side = math.max(28.0, (constraints.maxWidth - 440) / 2);
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(side, 24, side, 28),
                      child: _buildContent(context, accentColor),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, Color accentColor) {
    final colors = context.appColors;
    final (primaryLabel, primaryRoute) = _primaryAction;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Center(
          child:
              Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accentColor.withValues(alpha: 0.12),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.4),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accentColor.withValues(alpha: 0.4),
                          blurRadius: 36,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: Icon(_icon, color: accentColor, size: 46),
                  )
                  .animate()
                  .scale(
                    begin: const Offset(0.3, 0.3),
                    end: const Offset(1, 1),
                    duration: 400.ms,
                    curve: Curves.elasticOut,
                  )
                  .fadeIn(duration: 200.ms),
        ),
        const SizedBox(height: 24),

        Text(
              _headline,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: accentColor,
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            )
            .animate(delay: 200.ms)
            .slideY(begin: 0.3, end: 0, duration: 300.ms, curve: Curves.easeOut)
            .fadeIn(duration: 300.ms),
        const SizedBox(height: 8),

        Text(
          _subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 3,
          ),
        ),

        const SizedBox(height: 32),

        _buildHero(colors)
            .animate(delay: 350.ms)
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.2, end: 0, duration: 300.ms),

        if (rankUp != null) ...[
          const SizedBox(height: 20),
          _RankUpBanner(rank: rankUp!)
              .animate(delay: 450.ms)
              .fadeIn(duration: 300.ms)
              .scale(
                begin: const Offset(0.8, 0.8),
                end: const Offset(1, 1),
                duration: 500.ms,
                curve: Curves.elasticOut,
              ),
        ],

        if (xpTotal != null && xpLines.isNotEmpty) ...[
          const SizedBox(height: 20),
          _XpCard(total: xpTotal!, lines: xpLines)
              .animate(delay: 500.ms)
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.15, end: 0, duration: 300.ms),
        ],

        if (badges.isNotEmpty) ...[
          const SizedBox(height: 20),
          _NewBadges(badges: badges),
        ],

        for (final theme in unlocked) ...[
          const SizedBox(height: 20),
          _UnlockCard(theme: theme)
              .animate(delay: 650.ms)
              .fadeIn(duration: 300.ms)
              .scale(
                begin: const Offset(0.9, 0.9),
                end: const Offset(1, 1),
                duration: 400.ms,
                curve: Curves.easeOutBack,
              ),
        ],

        // Pushes the buttons to the bottom (thumb reach on phones);
        // the minimum gap applies when the screen is short.
        const Spacer(flex: 2),
        const SizedBox(height: 40),

        _ResultButton(
          label: primaryLabel,
          color: accentColor,
          onTap: () => context.go(primaryRoute),
        ).animate(delay: 500.ms).fadeIn(duration: 250.ms),
        const SizedBox(height: 14),

        _ResultButton(
          label: 'HOME',
          color: colors.textSecondary,
          onTap: () => context.go('/'),
        ).animate(delay: 600.ms).fadeIn(duration: 250.ms),
      ],
    );
  }

  /// The big number in the middle, plus any badges under it.
  Widget _buildHero(AppColorsExtension colors) {
    final String? label;
    final String? value;
    switch (mode) {
      case GameMode.timeAttack:
        label = 'PUZZLES SOLVED';
        value = '$solved';
      case GameMode.zen:
        // Zen has no clock, so there's no number to show.
        label = null;
        value = null;
      case GameMode.classic:
      case GameMode.daily:
        label = won ? 'YOUR TIME' : 'TIME PLAYED';
        value = DurationFormatter.format(duration);
    }

    return Column(
      children: [
        if (label != null && value != null) ...[
          Text(
            label,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: colors.primaryNeon,
              fontSize: 64,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
              shadows: [
                Shadow(
                  color: colors.primaryNeon.withValues(alpha: 0.5),
                  blurRadius: 24,
                ),
              ],
            ),
          ),
        ] else
          Text(
            'No clock, no pressure.\nNicely done.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 16,
              height: 1.5,
            ),
          ),
        if (isNewBest && (won || mode == GameMode.timeAttack)) ...[
          const SizedBox(height: 14),
          _Badge(
            icon: Icons.star_rounded,
            text: mode == GameMode.timeAttack
                ? 'New Record!'
                : 'New Best Time!',
            color: colors.secondaryNeon,
          ),
        ],
        if (streak > 0) ...[
          const SizedBox(height: 14),
          _Badge(
            icon: Icons.local_fire_department_rounded,
            text: streak == 1 ? 'Streak started!' : '$streak-day streak!',
            color: kStreakOrange,
          ),
        ],
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _Badge({required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.6), width: 1.5),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.2), blurRadius: 10),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Big celebratory "RANK UP" strip in the new rank's color.
class _RankUpBanner extends StatelessWidget {
  final Rank rank;

  const _RankUpBanner({required this.rank});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [
            rank.color.withValues(alpha: 0.28),
            rank.color.withValues(alpha: 0.08),
          ],
        ),
        border: Border.all(color: rank.color, width: 1.5),
        boxShadow: [
          BoxShadow(color: rank.color.withValues(alpha: 0.4), blurRadius: 24),
        ],
      ),
      child: Row(
        children: [
          Icon(rank.icon, color: rank.color, size: 36)
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scale(
                begin: const Offset(1, 1),
                end: const Offset(1.15, 1.15),
                duration: 700.ms,
                curve: Curves.easeInOut,
              ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RANK UP!',
                  style: TextStyle(
                    color: rank.color,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.5,
                  ),
                ),
                Text(
                  'You are now ${rank.name}',
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "+145 XP" with the bonuses that made it up and a bar filling toward the
/// next rank.
class _XpCard extends StatelessWidget {
  final int total;
  final List<XpLine> lines;

  const _XpCard({required this.total, required this.lines});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final gained = lines.fold(0, (s, l) => s + l.$2);
    final before = (total - gained).clamp(0, total);
    final rank = Ranks.forXp(total);
    final next = Ranks.next(rank);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Counts up from 0 to the XP earned.
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: gained),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => Text(
                  '+$v XP',
                  style: TextStyle(
                    color: rank.color,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const Spacer(),
              Icon(rank.icon, color: rank.color, size: 18),
              const SizedBox(width: 4),
              Text(
                rank.name,
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (label, amount) in lines)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$label +$amount',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          // The bar fills from where you were to where you are now.
          TweenAnimationBuilder<double>(
            tween: Tween(begin: before.toDouble(), end: total.toDouble()),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => XpBar(xp: v.round()),
          ),
          const SizedBox(height: 6),
          Text(
            next == null
                ? '$total XP · top rank'
                : '$total XP · ${next.minXp - total} to ${next.name}',
            style: TextStyle(color: colors.textSecondary, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

/// Medals earned this game, popping in one after another.
class _NewBadges extends StatelessWidget {
  final List<EarnedBadge> badges;

  const _NewBadges({required this.badges});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    const maxShown = 4;
    final shown = badges.take(maxShown).toList();
    final extra = badges.length - shown.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          badges.length == 1 ? 'NEW BADGE' : 'NEW BADGES',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 2.5,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 12,
          children: [
            for (final (i, b) in shown.indexed)
              SizedBox(
                    width: 78,
                    child: Column(
                      children: [
                        BadgeMedal(
                          icon: b.achievement.icon,
                          color: b.color,
                          size: 56,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          b.achievement.name,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                        Text(
                          BadgeTier.name(b.level, b.achievement.levels),
                          style: TextStyle(color: b.color, fontSize: 10.5),
                        ),
                      ],
                    ),
                  )
                  .animate(delay: (700 + i * 180).ms)
                  .fadeIn(duration: 200.ms)
                  .scale(
                    begin: const Offset(0.3, 0.3),
                    end: const Offset(1, 1),
                    duration: 450.ms,
                    curve: Curves.elasticOut,
                  ),
          ],
        ),
        if (extra > 0) ...[
          const SizedBox(height: 8),
          Text(
            '+$extra more in the Trophy Room',
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.textSecondary, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

/// "New board theme unlocked" announcement.
class _UnlockCard extends ConsumerWidget {
  final BoardTheme theme;

  const _UnlockCard({required this.theme});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final accent = theme.accent(Theme.of(context).brightness);
    final inUse = ref.watch(boardThemeProvider).id == theme.id;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.7), width: 1.5),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: 0.3), blurRadius: 22),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 120,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ThemeScene(theme: theme),
                Positioned(
                  left: 10,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_open_rounded,
                          size: 13,
                          color: theme
                              .palette(Theme.of(context).brightness)
                              .background,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'UNLOCKED',
                          style: TextStyle(
                            color: theme
                                .palette(Theme.of(context).brightness)
                                .background,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        theme.name,
                        style: TextStyle(
                          color: accent,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        theme.tagline,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: inUse
                      ? null
                      : () {
                          SoundService().playTap();
                          ref.read(boardThemeProvider.notifier).select(theme);
                        },
                  style: TextButton.styleFrom(
                    backgroundColor: inUse ? Colors.transparent : accent,
                    foregroundColor: theme
                        .palette(Theme.of(context).brightness)
                        .background,
                    disabledForegroundColor: accent,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    inUse ? 'In use ✓' : 'Use it',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultButton extends StatefulWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ResultButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  State<_ResultButton> createState() => _ResultButtonState();
}

class _ResultButtonState extends State<_ResultButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        SoundService().playTap();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: widget.color.withValues(alpha: _pressed ? 0.18 : 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.color.withValues(alpha: _pressed ? 0.9 : 0.55),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: _pressed ? 0.25 : 0.12),
                blurRadius: 12,
              ),
            ],
          ),
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: widget.color,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.5,
            ),
          ),
        ),
      ),
    );
  }
}
