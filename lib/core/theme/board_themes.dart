import 'package:flutter/material.dart';
import 'package:sudoku/core/theme/app_colors.dart';
import 'package:sudoku/data/models/player_progress.dart';

/// Animated scenery drawn behind the game for an unlocked theme.
enum ThemeEffect {
  none,

  /// Retro sunset and a perspective grid rolling toward you.
  synthwave,

  /// Falling columns of glowing code.
  matrixRain,

  /// Drifting northern lights and gentle snowfall.
  aurora,

  /// Glowing embers rising from a heat haze.
  embers,

  /// Tumbling gold leaf that flashes as it turns, rising gold dust and
  /// twinkling glints.
  goldRush,
}

/// The colors a theme paints the game with, for one brightness.
@immutable
class ThemePalette {
  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color border;

  /// Main accent: selection, grid, timer, number pad, your entries.
  final Color primary;

  /// Second accent: correctly placed numbers and completed lines.
  final Color secondary;

  /// Hints and notes.
  final Color hint;

  const ThemePalette({
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.border,
    required this.primary,
    required this.secondary,
    required this.hint,
  });
}

/// A skin for the game screen: a full palette for dark and light mode plus
/// an animated backdrop. Red for mistakes and lives never changes, so the
/// board stays readable in every theme.
class BoardTheme {
  final String id;
  final String name;

  /// One-line flavor text shown in the picker and unlock card.
  final String tagline;

  final ThemePalette dark;
  final ThemePalette light;
  final ThemeEffect effect;

  /// A band of light sweeps across the board's border every few seconds.
  final bool shimmer;

  /// Short "how to unlock" text, shown while locked.
  final String requirement;

  final bool Function(PlayerProgress p) isUnlocked;

  const BoardTheme({
    required this.id,
    required this.name,
    required this.tagline,
    required this.dark,
    required this.light,
    required this.effect,
    this.shimmer = false,
    required this.requirement,
    required this.isUnlocked,
  });

  ThemePalette palette(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  Color accent(Brightness brightness) => palette(brightness).primary;

  /// [base] repainted with this theme's palette.
  AppColorsExtension applyTo(AppColorsExtension base, Brightness brightness) {
    final p = palette(brightness);
    return base.copyWith(
      background: p.background,
      surface: p.surface,
      surfaceVariant: p.surfaceVariant,
      border: p.border,
      primaryNeon: p.primary,
      secondaryNeon: p.secondary,
      accentPurple: p.hint,
    );
  }
}

class BoardThemes {
  BoardThemes._();

  static const String defaultId = 'neon';

  static final List<BoardTheme> all = [
    BoardTheme(
      id: defaultId,
      name: 'Neon Cyan',
      tagline: 'The original glow',
      effect: ThemeEffect.none,
      // Same as the app's own colors, so the default looks exactly as before.
      dark: ThemePalette(
        background: AppColorsExtension.dark.background,
        surface: AppColorsExtension.dark.surface,
        surfaceVariant: AppColorsExtension.dark.surfaceVariant,
        border: AppColorsExtension.dark.border,
        primary: AppColorsExtension.dark.primaryNeon,
        secondary: AppColorsExtension.dark.secondaryNeon,
        hint: AppColorsExtension.dark.accentPurple,
      ),
      light: ThemePalette(
        background: AppColorsExtension.light.background,
        surface: AppColorsExtension.light.surface,
        surfaceVariant: AppColorsExtension.light.surfaceVariant,
        border: AppColorsExtension.light.border,
        primary: AppColorsExtension.light.primaryNeon,
        secondary: AppColorsExtension.light.secondaryNeon,
        hint: AppColorsExtension.light.accentPurple,
      ),
      requirement: 'Unlocked from the start',
      isUnlocked: (_) => true,
    ),
    BoardTheme(
      id: 'synthwave',
      name: 'Synthwave',
      tagline: 'Retro sunset, endless grid',
      effect: ThemeEffect.synthwave,
      dark: const ThemePalette(
        background: Color(0xFF16082A),
        surface: Color(0xFF241040),
        surfaceVariant: Color(0xFF331857),
        border: Color(0xFF55287F),
        primary: Color(0xFFFF4FB8),
        secondary: Color(0xFF22E4FF),
        hint: Color(0xFFFFB443),
      ),
      light: const ThemePalette(
        background: Color(0xFFFCEFFA),
        surface: Color(0xFFFFFFFF),
        surfaceVariant: Color(0xFFF6DDF1),
        border: Color(0xFFE9C2E2),
        primary: Color(0xFFC2187A),
        secondary: Color(0xFF00809C),
        hint: Color(0xFFB45309),
      ),
      requirement: 'Win 3 games',
      isUnlocked: (p) => p.wins >= 3,
    ),
    BoardTheme(
      id: 'matrix',
      name: 'Matrix',
      tagline: 'Digital rain, falling code',
      effect: ThemeEffect.matrixRain,
      dark: const ThemePalette(
        background: Color(0xFF010903),
        surface: Color(0xFF051409),
        surfaceVariant: Color(0xFF0A2212),
        border: Color(0xFF134A26),
        primary: Color(0xFF3DFF8A),
        secondary: Color(0xFFC6FFDA),
        hint: Color(0xFF9DFF3D),
      ),
      light: const ThemePalette(
        background: Color(0xFFEDF8F0),
        surface: Color(0xFFFFFFFF),
        surfaceVariant: Color(0xFFDDF1E3),
        border: Color(0xFFB9DFC5),
        primary: Color(0xFF0E8A45),
        secondary: Color(0xFF14532D),
        hint: Color(0xFF4D7C0F),
      ),
      requirement: 'Complete 3 Daily Challenges',
      isUnlocked: (p) => p.dailyCompleted.length >= 3,
    ),
    BoardTheme(
      id: 'arctic',
      name: 'Arctic',
      tagline: 'Northern lights and snowfall',
      effect: ThemeEffect.aurora,
      dark: const ThemePalette(
        background: Color(0xFF06111F),
        surface: Color(0xFF0D1F33),
        surfaceVariant: Color(0xFF142D49),
        border: Color(0xFF274C70),
        primary: Color(0xFF8AB4FF),
        secondary: Color(0xFF6FFFE0),
        hint: Color(0xFFC3A6FF),
      ),
      light: const ThemePalette(
        background: Color(0xFFEEF4FC),
        surface: Color(0xFFFFFFFF),
        surfaceVariant: Color(0xFFDDE9F8),
        border: Color(0xFFBCD2EE),
        primary: Color(0xFF2F5FD0),
        secondary: Color(0xFF0F766E),
        hint: Color(0xFF6D28D9),
      ),
      requirement: 'Solve 3 puzzles in one Time Attack',
      isUnlocked: (p) => p.timeAttackBest >= 3,
    ),
    BoardTheme(
      id: 'inferno',
      name: 'Inferno',
      tagline: 'Rising embers, molten glow',
      effect: ThemeEffect.embers,
      dark: const ThemePalette(
        background: Color(0xFF130604),
        surface: Color(0xFF220E08),
        surfaceVariant: Color(0xFF33160C),
        border: Color(0xFF5E2A14),
        primary: Color(0xFFFF7A1A),
        secondary: Color(0xFFFFD166),
        hint: Color(0xFFFF4D8D),
      ),
      light: const ThemePalette(
        background: Color(0xFFFDF1EA),
        surface: Color(0xFFFFFFFF),
        surfaceVariant: Color(0xFFFAE0D2),
        border: Color(0xFFF0C4AC),
        primary: Color(0xFFC2410C),
        secondary: Color(0xFFA16207),
        hint: Color(0xFFBE185D),
      ),
      requirement: 'Win a Hard or Impossible game',
      isUnlocked: (p) => p.hardWins >= 1,
    ),
    BoardTheme(
      // id stays 'solar' so players who already picked it keep it.
      id: 'solar',
      name: 'Royal Gold',
      tagline: 'Falling gold for true champions',
      effect: ThemeEffect.goldRush,
      shimmer: true,
      dark: const ThemePalette(
        background: Color(0xFF0B0906),
        surface: Color(0xFF17130B),
        surfaceVariant: Color(0xFF241D0F),
        border: Color(0xFF4A3B17),
        primary: Color(0xFFFFC94A),
        secondary: Color(0xFFFFF0B3),
        hint: Color(0xFFFF9E57),
      ),
      light: const ThemePalette(
        background: Color(0xFFFFFAEB),
        surface: Color(0xFFFFFFFF),
        surfaceVariant: Color(0xFFFBEFC8),
        border: Color(0xFFEBD48E),
        primary: Color(0xFFB07A00),
        secondary: Color(0xFF7A4A00),
        hint: Color(0xFFC2410C),
      ),
      requirement: 'Reach a 7-day streak',
      isUnlocked: (p) => p.bestStreak >= 7,
    ),
  ];

  static BoardTheme byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.first);
}
