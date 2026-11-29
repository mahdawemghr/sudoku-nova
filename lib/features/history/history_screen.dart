import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sudoku/core/services/sound_service.dart';
import 'package:sudoku/core/theme/app_colors.dart';
import 'package:sudoku/data/models/game_record.dart';
import 'package:sudoku/data/repositories/game_repository.dart';
import 'package:sudoku/features/history/widgets/history_tile.dart';
import 'package:intl/intl.dart';
import 'package:sudoku/core/utils/duration_formatter.dart';
import 'package:sudoku/shared/widgets/nova_page.dart';

final historyProvider = FutureProvider.autoDispose<List<GameRecord>>((
  ref,
) async {
  return GameRepository().getHistory();
});

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(historyProvider);
    final colors = context.appColors;

    return NovaPage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: colors.textSecondary,
            ),
            onPressed: () {
              SoundService().playTap();
              context.pop();
            },
          ),
          title: Text(
            'History',
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          centerTitle: true,
        ),
        body: historyAsync.when(
          loading: () => Center(
            child: CircularProgressIndicator(
              color: colors.primaryNeon,
              strokeWidth: 2,
            ),
          ),
          error: (e, s) => Center(
            child: Text(
              'Could not load history.',
              style: TextStyle(color: colors.textSecondary),
            ),
          ),
          data: (records) {
            if (records.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                          Icons.history_rounded,
                          color: colors.textDisabled,
                          size: 56,
                        )
                        .animate()
                        .fadeIn(duration: 400.ms)
                        .scale(
                          begin: const Offset(0.7, 0.7),
                          end: const Offset(1, 1),
                          duration: 400.ms,
                          curve: Curves.easeOut,
                        ),
                    const SizedBox(height: 16),
                    Text(
                          'No games yet.',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                        .animate(delay: 100.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.2, end: 0, duration: 300.ms),
                    const SizedBox(height: 6),
                    Text(
                      'Start playing to see your history here.',
                      style: TextStyle(
                        color: colors.textDisabled,
                        fontSize: 14,
                      ),
                    ).animate(delay: 180.ms).fadeIn(duration: 300.ms),
                  ],
                ),
              );
            }

            final sorted = List<GameRecord>.from(records)
              ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

            // Flatten into: summary, then a date label before each new day.
            final items = <Widget>[_Summary(records: sorted)];
            String? lastDay;
            var step = 1;
            for (final record in sorted) {
              final day = _dayLabel(record.completedAt);
              if (day != lastDay) {
                items.add(_DayLabel(day));
                lastDay = day;
              }
              final i = step++;
              items.add(
                HistoryTile(
                      record: record,
                      onTap: record.id == null
                          ? null
                          : () {
                              SoundService().playTap();
                              context.push('/history/game?id=${record.id}');
                            },
                    )
                    // Stagger only the first screenful; later rows just appear.
                    .animate(delay: (i < 12 ? i * 40 : 0).ms)
                    .fadeIn(duration: 280.ms)
                    .slideX(
                      begin: 0.08,
                      end: 0,
                      duration: 280.ms,
                      curve: Curves.easeOut,
                    ),
              );
            }

            return NovaContent(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: items,
              ),
            );
          },
        ),
      ),
    );
  }

  static String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'TODAY';
    if (diff == 1) return 'YESTERDAY';
    if (diff < 7) return DateFormat('EEEE').format(d).toUpperCase();
    return DateFormat('MMM d, yyyy').format(d).toUpperCase();
  }
}

class _DayLabel extends StatelessWidget {
  final String text;

  const _DayLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 6),
    child: Text(
      text,
      style: TextStyle(
        color: context.appColors.textSecondary,
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 2,
      ),
    ),
  );
}

/// Headline numbers across all saved games.
class _Summary extends StatelessWidget {
  final List<GameRecord> records;

  const _Summary({required this.records});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final wins = records.where((r) => r.won).toList();
    final rate = records.isEmpty
        ? 0
        : (wins.length * 100 / records.length).round();
    final avg = wins.isEmpty
        ? null
        : wins.fold<int>(0, (s, r) => s + r.durationSeconds) ~/ wins.length;

    Widget stat(String value, String label, Color color) => Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
                shadows: [
                  Shadow(color: color.withValues(alpha: 0.5), blurRadius: 12),
                ],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(color: colors.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );

    Widget divider() => Container(width: 1, height: 34, color: colors.border);

    return Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: colors.primaryNeon.withValues(alpha: 0.35),
            ),
            boxShadow: [
              BoxShadow(
                color: colors.primaryNeon.withValues(alpha: 0.10),
                blurRadius: 20,
              ),
            ],
          ),
          child: Row(
            children: [
              stat('${records.length}', 'Games', colors.primaryNeon),
              divider(),
              stat('${wins.length}', 'Wins', colors.secondaryNeon),
              divider(),
              stat('$rate%', 'Win rate', colors.accentPurple),
              divider(),
              stat(
                avg == null ? '—' : DurationFormatter.format(avg),
                'Avg win',
                kStreakOrange,
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: 300.ms)
        .slideY(begin: -0.1, end: 0, duration: 300.ms);
  }
}
