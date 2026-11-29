import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sudoku/core/services/daily_challenge.dart';
import 'package:sudoku/core/services/sound_service.dart';
import 'package:sudoku/core/theme/app_colors.dart';
import 'package:sudoku/data/models/difficulty.dart';
import 'package:sudoku/shared/difficulty_style.dart';

/// Today's challenge + the streak flame. Tapping starts (or resumes) the
/// daily puzzle; once it's solved the card shows a done state until tomorrow.
class DailyCard extends StatefulWidget {
  final int streak;
  final bool doneToday;
  final VoidCallback onTap;

  const DailyCard({
    super.key,
    required this.streak,
    required this.doneToday,
    required this.onTap,
  });

  @override
  State<DailyCard> createState() => _DailyCardState();
}

class _DailyCardState extends State<DailyCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final key = DailyChallenge.keyFor();
    final difficulty = DailyChallenge.difficultyFor(key);
    final date = DateFormat('EEE, MMM d').format(DateTime.now());
    final done = widget.doneToday;
    final accent = done ? colors.secondaryNeon : kStreakOrange;

    return Semantics(
      button: !done,
      label: done
          ? 'Daily challenge completed. ${widget.streak} day streak.'
          : 'Daily challenge, ${difficulty.displayName}. ${widget.streak} day streak.',
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: done ? null : (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: done
            ? null
            : (_) {
                setState(() => _pressed = false);
                SoundService().playTap();
                widget.onTap();
              },
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: accent.withValues(alpha: 0.55),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.14),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DAILY CHALLENGE',
                        style: TextStyle(
                          color: accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        done ? 'Solved — see you tomorrow' : date,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: difficulty.color(colors),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            difficulty.displayName,
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _StreakFlame(streak: widget.streak, lit: done),
                const SizedBox(width: 10),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: done ? 0.15 : 1),
                  ),
                  child: Icon(
                    done ? Icons.check_rounded : Icons.play_arrow_rounded,
                    color: done ? accent : colors.background,
                    size: 26,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Flame + streak count. Grey until today's puzzle is solved, so the player
/// can see at a glance whether the streak still needs saving today.
class _StreakFlame extends StatelessWidget {
  final int streak;
  final bool lit;

  const _StreakFlame({required this.streak, required this.lit});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final color = lit ? kStreakOrange : colors.textSecondary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.local_fire_department_rounded,
          color: color,
          size: 26,
          shadows: lit
              ? [
                  Shadow(
                    color: kStreakOrange.withValues(alpha: 0.7),
                    blurRadius: 14,
                  ),
                ]
              : null,
        ),
        Text(
          '$streak',
          style: TextStyle(
            color: color,
            fontSize: 15,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
