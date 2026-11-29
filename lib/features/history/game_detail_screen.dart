import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sudoku/shared/widgets/nova_page.dart';
import 'package:sudoku/core/services/sound_service.dart';
import 'package:sudoku/core/theme/app_colors.dart';
import 'package:sudoku/core/utils/date_formatter.dart';
import 'package:sudoku/core/utils/duration_formatter.dart';
import 'package:sudoku/data/models/difficulty.dart';
import 'package:sudoku/data/models/game_mode.dart';
import 'package:sudoku/data/models/game_record.dart';
import 'package:sudoku/data/repositories/game_repository.dart';
import 'package:sudoku/data/repositories/stats_repository.dart';
import 'package:sudoku/shared/difficulty_style.dart';

/// A saved game plus the player's best time for its difficulty.
typedef _Detail = ({GameRecord record, int? bestTime});

final _gameDetailProvider = FutureProvider.autoDispose.family<_Detail?, int>((
  ref,
  id,
) async {
  final record = await GameRepository().getRecord(id);
  if (record == null) return null;
  final best = await StatsRepository().getBestTime(record.difficulty);
  return (record: record, bestTime: best);
});

/// Everything about one finished game: result, stats, and the board as it
/// ended.
class GameDetailScreen extends ConsumerWidget {
  final int id;

  const GameDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final detail = ref.watch(_gameDetailProvider(id));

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
              context.canPop() ? context.pop() : context.go('/history');
            },
          ),
          title: Text(
            'Game Details',
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          centerTitle: true,
        ),
        body: detail.when(
          loading: () => Center(
            child: CircularProgressIndicator(
              color: colors.primaryNeon,
              strokeWidth: 2,
            ),
          ),
          error: (e, _) => _Message('Could not load this game.'),
          data: (d) => d == null
              ? _Message('This game is no longer in your history.')
              : _DetailBody(record: d.record, bestTime: d.bestTime),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String text;

  const _Message(this.text);

  @override
  Widget build(BuildContext context) => Center(
    child: Text(text, style: TextStyle(color: context.appColors.textSecondary)),
  );
}

class _DetailBody extends StatelessWidget {
  final GameRecord record;
  final int? bestTime;

  const _DetailBody({required this.record, required this.bestTime});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final r = record;

    Widget enter(Widget child, int step) => child
        .animate(delay: (step * 60).ms)
        .fadeIn(duration: 260.ms)
        .slideY(begin: 0.06, end: 0, duration: 260.ms, curve: Curves.easeOut);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            enter(_Header(record: r), 0),
            const SizedBox(height: 14),
            enter(_Stats(record: r, bestTime: bestTime), 1),
            const SizedBox(height: 24),
            enter(
              Text(
                'FINAL BOARD',
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.2,
                ),
              ),
              2,
            ),
            const SizedBox(height: 10),
            enter(
              r.hasBoard
                  ? _FinalBoard(record: r)
                  : Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.grid_off_rounded,
                            color: colors.textDisabled,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'The board wasn\'t saved for this game — it was '
                              'played before boards were recorded. Games you '
                              'play from now on will show it here.',
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
              3,
            ),
            const SizedBox(height: 24),
            enter(
              FilledButton.icon(
                onPressed: () {
                  SoundService().playTap();
                  context.go(
                    r.mode == GameMode.daily
                        ? '/difficulty'
                        : '/game?difficulty=${r.difficulty.label}',
                  );
                },
                icon: const Icon(Icons.replay_rounded),
                label: Text(
                  r.mode == GameMode.daily
                      ? 'Start a new game'
                      : 'Play ${r.difficulty.displayName} again',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primaryNeon,
                  foregroundColor: colors.background,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              4,
            ),
          ],
        ),
      ),
    );
  }
}

/// Result, mode/difficulty and when it was played.
class _Header extends StatelessWidget {
  final GameRecord record;

  const _Header({required this.record});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final r = record;
    final accent = r.won ? colors.secondaryNeon : colors.errorRed;
    final modeLabel = r.mode == GameMode.classic
        ? ''
        : '${r.mode.displayName} · ';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.5), width: 1.5),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: 0.12), blurRadius: 18),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.12),
              border: Border.all(
                color: accent.withValues(alpha: 0.6),
                width: 1.5,
              ),
            ),
            child: Icon(
              r.won
                  ? Icons.emoji_events_rounded
                  : Icons.sentiment_dissatisfied_rounded,
              color: accent,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.won ? 'Puzzle Solved' : 'Game Over',
                  style: TextStyle(
                    color: accent,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: r.difficulty.color(colors),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '$modeLabel${r.difficulty.displayName}',
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormatter.formatWithTime(r.completedAt),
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

/// Time, mistakes, hints, XP — plus how the time compares to your best.
class _Stats extends StatelessWidget {
  final GameRecord record;
  final int? bestTime;

  const _Stats({required this.record, required this.bestTime});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final r = record;

    String? vsBest;
    Color vsColor = colors.textSecondary;
    if (r.won && bestTime != null) {
      final diff = r.durationSeconds - bestTime!;
      if (diff <= 0) {
        vsBest = 'Your best ${r.difficulty.displayName} time!';
        vsColor = colors.secondaryNeon;
      } else {
        vsBest =
            '${DurationFormatter.format(diff)} slower than your best '
            '(${DurationFormatter.format(bestTime!)})';
      }
    }

    final tiles = [
      _StatTile(
        Icons.timer_outlined,
        'Time',
        DurationFormatter.format(r.durationSeconds),
        colors.primaryNeon,
      ),
      _StatTile(
        Icons.close_rounded,
        'Mistakes',
        '${r.mistakes}',
        r.mistakes == 0 ? colors.secondaryNeon : colors.errorRed,
      ),
      if (r.hintsUsed != null)
        _StatTile(
          Icons.lightbulb_rounded,
          'Hints',
          '${r.hintsUsed}',
          colors.accentPurple,
        ),
      if (r.xp != null)
        _StatTile(Icons.auto_awesome_rounded, 'XP', '+${r.xp}', kStreakOrange),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final (i, t) in tiles.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: t),
            ],
          ],
        ),
        if (vsBest != null) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                vsColor == colors.secondaryNeon
                    ? Icons.star_rounded
                    : Icons.trending_up_rounded,
                size: 16,
                color: vsColor,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  vsBest,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: vsColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatTile(this.icon, this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Text(
            label,
            style: TextStyle(color: colors.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/// Read-only board: given numbers, your correct answers, your wrong ones,
/// and (optionally, for unfinished games) the missing solution.
class _FinalBoard extends StatefulWidget {
  final GameRecord record;

  const _FinalBoard({required this.record});

  @override
  State<_FinalBoard> createState() => _FinalBoardState();
}

class _FinalBoardState extends State<_FinalBoard> {
  bool _showSolution = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final puzzle = widget.record.puzzle!;
    final solution = widget.record.solution!;
    final grid = widget.record.finalGrid!;

    var wrong = 0, missing = 0;
    for (var r = 0; r < 9; r++) {
      for (var c = 0; c < 9; c++) {
        if (puzzle[r][c] != 0) continue;
        if (grid[r][c] == 0) {
          missing++;
        } else if (grid[r][c] != solution[r][c]) {
          wrong++;
        }
      }
    }
    final incomplete = wrong + missing > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border.all(color: colors.primaryNeon, width: 2),
              boxShadow: [
                BoxShadow(
                  color: colors.primaryNeon.withValues(alpha: 0.15),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Column(
              children: [
                for (var r = 0; r < 9; r++)
                  Expanded(
                    child: Row(
                      children: [
                        for (var c = 0; c < 9; c++)
                          Expanded(
                            child: _cell(context, r, c, puzzle, solution, grid),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 6,
          children: [
            _Legend(colors.textPrimary, 'Given'),
            _Legend(colors.secondaryNeon, 'Your answers'),
            if (wrong > 0) _Legend(colors.errorRed, '$wrong wrong'),
            if (missing > 0) _Legend(colors.textDisabled, '$missing empty'),
          ],
        ),
        if (incomplete) ...[
          const SizedBox(height: 6),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _showSolution,
            onChanged: (v) => setState(() => _showSolution = v),
            activeTrackColor: colors.primaryNeon.withValues(alpha: 0.4),
            activeThumbColor: colors.primaryNeon,
            title: Text(
              'Show solution',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Reveal the correct numbers you were missing',
              style: TextStyle(color: colors.textSecondary, fontSize: 12),
            ),
          ),
        ],
      ],
    );
  }

  Widget _cell(
    BuildContext context,
    int r,
    int c,
    List<List<int>> puzzle,
    List<List<int>> solution,
    List<List<int>> grid,
  ) {
    final colors = context.appColors;
    final given = puzzle[r][c] != 0;
    final value = grid[r][c];
    final correct = solution[r][c];
    final isWrong = !given && value != 0 && value != correct;
    final isEmpty = !given && value == 0;

    String text = '';
    Color color = colors.textPrimary;
    FontWeight weight = FontWeight.w800;
    Color bg = given ? colors.surfaceVariant : colors.surface;

    if (given) {
      text = '$value';
    } else if (isWrong) {
      // Show what you entered; with the solution on, show the right number.
      text = _showSolution ? '$correct' : '$value';
      color = _showSolution ? colors.textDisabled : colors.errorRed;
      bg = colors.errorRed.withValues(alpha: 0.16);
      weight = FontWeight.w700;
    } else if (isEmpty) {
      text = _showSolution ? '$correct' : '';
      color = colors.textDisabled;
      weight = FontWeight.w500;
    } else {
      text = '$value';
      color = colors.secondaryNeon;
      weight = FontWeight.w600;
    }

    final thin = BorderSide(color: colors.border, width: 0.5);
    final thick = BorderSide(
      color: colors.primaryNeon.withValues(alpha: 0.8),
      width: 1.5,
    );
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          right: c == 8 ? BorderSide.none : (c % 3 == 2 ? thick : thin),
          bottom: r == 8 ? BorderSide.none : (r % 3 == 2 ? thick : thin),
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: weight,
            fontStyle: isEmpty && _showSolution
                ? FontStyle.italic
                : FontStyle.normal,
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend(this.color, this.label);

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 5),
      Text(
        label,
        style: TextStyle(color: context.appColors.textSecondary, fontSize: 12),
      ),
    ],
  );
}
