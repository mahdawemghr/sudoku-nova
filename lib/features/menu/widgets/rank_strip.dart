import 'package:flutter/material.dart';
import 'package:sudoku/core/progression/achievements.dart';
import 'package:sudoku/core/progression/ranks.dart';
import 'package:sudoku/core/services/sound_service.dart';
import 'package:sudoku/core/theme/app_colors.dart';
import 'package:sudoku/data/models/player_progress.dart';
import 'package:sudoku/features/achievements/achievements_screen.dart'
    show XpBar;

/// One-line rank summary on the menu: rank, XP bar, badge count. Opens the
/// Trophy Room.
class RankStrip extends StatefulWidget {
  final PlayerProgress progress;
  final VoidCallback onTap;

  const RankStrip({super.key, required this.progress, required this.onTap});

  @override
  State<RankStrip> createState() => _RankStripState();
}

class _RankStripState extends State<RankStrip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final p = widget.progress;
    final rank = Ranks.forXp(p.xp);
    final earned = Achievements.earnedBadges(p);

    return Semantics(
      button: true,
      label:
          'Rank ${rank.name}, ${p.xp} XP. $earned of '
          '${Achievements.totalBadges} badges. Open Trophy Room.',
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) {
          setState(() => _pressed = false);
          SoundService().playTap();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1,
          duration: const Duration(milliseconds: 100),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: rank.color.withValues(alpha: 0.45)),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: rank.color.withValues(alpha: 0.15),
                    border: Border.all(color: rank.color, width: 1.5),
                  ),
                  child: Icon(rank.icon, color: rank.color, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              rank.name,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: rank.color,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${p.xp} XP',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      XpBar(xp: p.xp, height: 5),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.emoji_events_rounded,
                  color: BadgeTier.gold,
                  size: 18,
                ),
                const SizedBox(width: 3),
                Text(
                  '$earned/${Achievements.totalBadges}',
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
