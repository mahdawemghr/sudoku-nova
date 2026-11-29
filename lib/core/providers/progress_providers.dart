import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sudoku/core/theme/board_themes.dart';
import 'package:sudoku/data/models/player_progress.dart';
import 'package:sudoku/data/repositories/progress_repository.dart';

/// Streak, daily completions, unlock counters. Re-read whenever a screen
/// that shows it is opened (autoDispose), so it's fresh after each game.
final progressProvider = FutureProvider.autoDispose<PlayerProgress>((ref) {
  return ProgressRepository().load();
});

/// The board theme the player picked in Settings.
final boardThemeProvider =
    StateNotifierProvider<BoardThemeNotifier, BoardTheme>(
      (ref) => BoardThemeNotifier(),
    );

class BoardThemeNotifier extends StateNotifier<BoardTheme> {
  final ProgressRepository _repo;

  BoardThemeNotifier({ProgressRepository? repo})
    : _repo = repo ?? ProgressRepository(),
      super(BoardThemes.all.first) {
    _load();
  }

  Future<void> _load() async {
    try {
      final id = await _repo.getBoardTheme();
      if (mounted) state = BoardThemes.byId(id);
    } catch (_) {
      // Keep the default theme if storage is unavailable.
    }
  }

  Future<void> select(BoardTheme theme) async {
    state = theme;
    await _repo.setBoardTheme(theme.id);
  }
}
