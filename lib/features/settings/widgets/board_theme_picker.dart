import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sudoku/core/providers/progress_providers.dart';
import 'package:sudoku/core/services/sound_service.dart';
import 'package:sudoku/core/theme/app_colors.dart';
import 'package:sudoku/core/theme/board_themes.dart';
import 'package:sudoku/data/models/player_progress.dart';
import 'package:sudoku/shared/widgets/theme_backdrop.dart';

/// Grid of board themes, each with a live animated preview. Unlocked ones
/// can be picked; locked ones show a greyed-out preview and what earns them.
class BoardThemePicker extends ConsumerWidget {
  const BoardThemePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(boardThemeProvider);
    final progress =
        ref.watch(progressProvider).valueOrNull ?? const PlayerProgress();

    return LayoutBuilder(
      builder: (context, constraints) {
        // 2 per row on phones, 3 when there's room.
        final perRow = constraints.maxWidth >= 480 ? 3 : 2;
        const gap = 10.0;
        final width = (constraints.maxWidth - gap * (perRow - 1)) / perRow;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final theme in BoardThemes.all)
              SizedBox(
                width: width,
                child: ThemePreviewTile(
                  theme: theme,
                  selected: theme.id == selected.id,
                  unlocked: theme.isUnlocked(progress),
                  onTap: () {
                    SoundService().playTap();
                    ref.read(boardThemeProvider.notifier).select(theme);
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class ThemePreviewTile extends StatelessWidget {
  final BoardTheme theme;
  final bool selected;
  final bool unlocked;
  final VoidCallback onTap;

  const ThemePreviewTile({
    super.key,
    required this.theme,
    required this.selected,
    required this.unlocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final accent = theme.accent(Theme.of(context).brightness);

    return Semantics(
      button: unlocked,
      selected: selected,
      label: unlocked
          ? '${theme.name} board theme. ${theme.tagline}'
          : '${theme.name}, locked. ${theme.requirement}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: unlocked ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? accent : colors.border,
              width: selected ? 2 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.35),
                      blurRadius: 16,
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 112,
                child: ThemeScene(theme: theme, locked: !unlocked),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            theme.name,
                            style: TextStyle(
                              color: unlocked
                                  ? colors.textPrimary
                                  : colors.textSecondary,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (selected)
                          Icon(
                            Icons.check_circle_rounded,
                            color: accent,
                            size: 18,
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      unlocked ? theme.tagline : theme.requirement,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 11.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A theme's scenery with a tiny glowing board on top. Used in the picker
/// and the "new theme unlocked" card. Locked scenes are grey and still.
class ThemeScene extends StatelessWidget {
  final BoardTheme theme;
  final bool locked;

  const ThemeScene({super.key, required this.theme, this.locked = false});

  @override
  Widget build(BuildContext context) {
    final p = theme.palette(Theme.of(context).brightness);

    Widget scene = ColoredBox(
      color: p.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ThemeBackdrop(theme: theme, animate: !locked, intensity: 1.2),
          Center(
            child: Stack(
              children: [
                _MiniBoard(palette: p),
                if (theme.shimmer && !locked)
                  Positioned.fill(
                    child: BoardShimmer(color: p.secondary, borderRadius: 6),
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    if (locked) {
      scene = Stack(
        fit: StackFit.expand,
        children: [
          ColorFiltered(
            // Greyscale: a teaser of the look without giving away the color.
            colorFilter: const ColorFilter.matrix(<double>[
              0.21, 0.72, 0.07, 0, 0, //
              0.21, 0.72, 0.07, 0, 0, //
              0.21, 0.72, 0.07, 0, 0, //
              0, 0, 0, 0.55, 0,
            ]),
            child: scene,
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      );
    }
    return scene;
  }
}

/// 3×3 board preview drawn in the theme's own palette.
class _MiniBoard extends StatelessWidget {
  final ThemePalette palette;

  const _MiniBoard({required this.palette});

  @override
  Widget build(BuildContext context) {
    // Given numbers, your entries (secondary) and the selected cell.
    const values = ['5', '', '3', '', '7', '', '1', '', '9'];
    const entries = {4};
    const selected = 6;
    return Container(
      width: 66,
      height: 66,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: palette.primary, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: palette.primary.withValues(alpha: 0.55),
            blurRadius: 14,
          ),
        ],
      ),
      child: GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 1.5,
        crossAxisSpacing: 1.5,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          for (var i = 0; i < 9; i++)
            Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i == selected
                    ? palette.primary.withValues(alpha: 0.35)
                    : (values[i].isNotEmpty && !entries.contains(i)
                          ? palette.surfaceVariant
                          : palette.surface),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Text(
                values[i],
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: entries.contains(i)
                      ? palette.secondary
                      : palette.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
