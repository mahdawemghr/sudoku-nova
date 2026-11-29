import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sudoku/core/providers/progress_providers.dart';
import 'package:sudoku/core/services/sound_service.dart';
import 'package:sudoku/core/theme/app_colors.dart';
import 'package:sudoku/core/theme/board_themes.dart';
import 'package:sudoku/data/models/player_progress.dart';
import 'package:sudoku/features/settings/widgets/board_theme_picker.dart';
import 'package:sudoku/shared/widgets/nova_page.dart';

/// Full page for browsing and choosing board themes: a big live preview of
/// the one in use, then every theme with its unlock status.
class ThemesScreen extends ConsumerWidget {
  const ThemesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final selected = ref.watch(boardThemeProvider);
    final progress =
        ref.watch(progressProvider).valueOrNull ?? const PlayerProgress();
    final unlocked = BoardThemes.all
        .where((t) => t.isUnlocked(progress))
        .length;
    final accent = selected.accent(Theme.of(context).brightness);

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
              context.canPop() ? context.pop() : context.go('/settings');
            },
          ),
          title: Text(
            'Board Themes',
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          centerTitle: true,
        ),
        body: NovaContent(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              // Showcase of the theme in use; animates when it changes.
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: Container(
                  key: ValueKey(selected.id),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: accent, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.35),
                        blurRadius: 26,
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      SizedBox(
                        height: 190,
                        width: double.infinity,
                        child: ThemeScene(theme: selected),
                      ),
                      Positioned(
                        left: 14,
                        bottom: 12,
                        right: 14,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'IN USE',
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                  Text(
                                    selected.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black87,
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    selected.tagline,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12.5,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black87,
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(duration: 300.ms),
              const SizedBox(height: 22),
              Row(
                children: [
                  Text(
                    'ALL THEMES',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.2,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.lock_open_rounded,
                    size: 15,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$unlocked / ${BoardThemes.all.length} unlocked',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const BoardThemePicker()
                  .animate(delay: 120.ms)
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.06, end: 0, duration: 300.ms),
              const SizedBox(height: 14),
              Text(
                'Locked themes unlock as you play — win games, keep your '
                'daily streak, and take on harder puzzles.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.textSecondary, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
