import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sudoku/core/providers/progress_providers.dart';
import 'package:sudoku/core/services/sound_service.dart';
import 'package:sudoku/core/theme/app_colors.dart';
import 'package:sudoku/data/models/difficulty.dart';
import 'package:sudoku/data/models/game_mode.dart';
import 'package:sudoku/data/models/saved_game.dart';
import 'package:sudoku/data/repositories/game_repository.dart';
import 'package:sudoku/engine/hint_explainer.dart';
import 'package:sudoku/features/game/controller/game_controller.dart';
import 'package:sudoku/features/game/state/game_state.dart';
import 'package:sudoku/features/game/widgets/action_buttons.dart';
import 'package:sudoku/features/game/widgets/game_hud.dart';
import 'package:sudoku/features/game/widgets/hint_banner.dart';
import 'package:sudoku/features/game/widgets/number_pad.dart';
import 'package:sudoku/features/game/widgets/out_of_lives_dialog.dart';
import 'package:sudoku/features/game/widgets/sudoku_board.dart';
import 'package:sudoku/shared/widgets/theme_backdrop.dart';

class GameScreen extends ConsumerStatefulWidget {
  final String? difficulty;
  final bool resume;
  final GameMode mode;

  const GameScreen({
    super.key,
    this.difficulty,
    this.resume = false,
    this.mode = GameMode.classic,
  });

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen>
    with WidgetsBindingObserver {
  late Difficulty _difficulty;
  HintExplanation? _activeHint;
  Timer? _hintTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _difficulty = widget.difficulty != null
        ? DifficultyExtension.fromString(widget.difficulty!)
        : Difficulty.easy;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final controller = ref.read(gameControllerProvider.notifier);

      controller.onGameOver = (outcome) {
        void navigate() {
          if (!mounted) return;
          final query = <String, String>{
            'won': '${outcome.won}',
            'duration': '${outcome.duration}',
            'difficulty': outcome.difficulty.label,
            'isNewBest': '${outcome.isNewBest}',
            'mode': outcome.mode.label,
            if (outcome.mode == GameMode.timeAttack)
              'solved': '${outcome.solved}',
            if (outcome.streak > 0) 'streak': '${outcome.streak}',
            if (outcome.unlocked.isNotEmpty)
              'unlocked': outcome.unlocked.map((t) => t.id).join(','),
            if (outcome.xp != null) ...{
              'xpTotal': '${outcome.xp!.totalXp}',
              // "label~amount|label~amount"
              'xpLines': outcome.xp!.award.lines
                  .map((l) => '${l.$1}~${l.$2}')
                  .join('|'),
              if (outcome.xp!.rankUp != null)
                'rankUp': '${outcome.xp!.rankUp!.index}',
            },
            if (outcome.badges.isNotEmpty)
              'badges': outcome.badges
                  .map((b) => '${b.achievement.id}:${b.level}')
                  .join(','),
          };
          context.go(Uri(path: '/result', queryParameters: query).toString());
        }

        if (!mounted) return;
        // Only a solved board plays the win celebration; a finished Time
        // Attack run ends on "time's up" instead.
        if (outcome.won &&
            ref.read(gameControllerProvider).phase == GamePhase.won) {
          Future.delayed(kWinCelebrationDelay, navigate);
        } else {
          navigate();
        }
      };

      controller.onHint = (explanation) {
        if (!mounted) return;
        setState(() => _activeHint = explanation);
        _hintTimer?.cancel();
        _hintTimer = Timer(const Duration(seconds: 5), () {
          if (mounted) _dismissHint();
        });
      };

      if (widget.resume) {
        SavedGame? saved;
        try {
          saved = await GameRepository().loadCurrentGame();
        } catch (e) {
          // Corrupted or schema-incompatible save data — fall back to a new
          // game instead of leaving the screen stuck on the loading spinner.
          debugPrint(
            '[GameScreen] loadCurrentGame failed, starting a new game: $e',
          );
        }
        if (saved != null) {
          await controller.resumeGame(saved);
        } else {
          await controller.startNewGame(_difficulty);
        }
      } else {
        switch (widget.mode) {
          case GameMode.classic:
            await controller.startNewGame(_difficulty);
          case GameMode.daily:
            await controller.startDailyChallenge();
          case GameMode.timeAttack:
            await controller.startTimeAttack();
          case GameMode.zen:
            await controller.startZen(_difficulty);
        }
      }
    });
  }

  String _title(GameState s) {
    switch (s.mode) {
      case GameMode.classic:
        return s.difficulty.displayName;
      case GameMode.daily:
        return 'Daily · ${s.difficulty.displayName}';
      case GameMode.timeAttack:
        return 'Time Attack';
      case GameMode.zen:
        return 'Zen · ${s.difficulty.displayName}';
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = ref.read(gameControllerProvider.notifier);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      controller.pauseTimer();
    } else if (state == AppLifecycleState.resumed) {
      controller.resumeTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hintTimer?.cancel();
    super.dispose();
  }

  void _exitToHome() {
    SoundService().playTap();
    final controller = ref.read(gameControllerProvider.notifier);
    controller.pauseTimer();
    context.go('/');
  }

  void _dismissHint() {
    if (_activeHint == null) return;
    _hintTimer?.cancel();
    SoundService().playDismiss();
    setState(() => _activeHint = null);
  }

  @override
  Widget build(BuildContext context) {
    // Re-skin the whole game screen with the chosen board theme.
    final theme = Theme.of(context);
    final boardTheme = ref.watch(boardThemeProvider);
    final gameState = ref.watch(gameControllerProvider);

    // Riverpod requires listen() in this State's own build, not a Builder's.
    ref.listen<GameState>(gameControllerProvider, (previous, next) {
      final justRanOut =
          previous?.phase != GamePhase.outOfLives &&
          next.phase == GamePhase.outOfLives;
      if (!justRanOut) return;

      final controller = ref.read(gameControllerProvider.notifier);
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => OutOfLivesDialog(
          onWatchAd: controller.requestRevive,
          onEndGame: controller.declineRevive,
        ),
      );
    });

    return Theme(
      data: theme.copyWith(
        extensions: [boardTheme.applyTo(context.appColors, theme.brightness)],
      ),
      // The theme's animated scenery sits behind the whole (transparent)
      // game screen.
      child: Builder(
        builder: (context) => ColoredBox(
          color: context.appColors.background,
          child: Stack(
            children: [
              Positioned.fill(child: ThemeBackdrop(theme: boardTheme)),
              _buildThemed(context, gameState),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemed(BuildContext context, GameState gameState) {
    final colors = context.appColors;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _exitToHome();
      },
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
            onPressed: _exitToHome,
          ),
          title: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: gameState.isLoading
                ? const SizedBox.shrink()
                : Text(
                    _title(gameState),
                    key: const ValueKey('title'),
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
          centerTitle: true,
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
              child: child,
            ),
          ),
          child: gameState.isLoading
              ? const _LoadingView(key: ValueKey('loading'))
              : _GameView(
                  key: const ValueKey('game'),
                  phase: gameState.phase,
                  hint: _activeHint,
                  onDismissHint: _dismissHint,
                  // build() already watches the theme, so read is enough here.
                  shimmer: ref.read(boardThemeProvider).shimmer,
                ),
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: colors.primaryNeon, strokeWidth: 2)
              .animate(onPlay: (c) => c.repeat())
              .rotate(duration: 1200.ms, curve: Curves.linear),
          const SizedBox(height: 20),
          Text(
                'Generating puzzle…',
                style: TextStyle(color: colors.textSecondary, fontSize: 14),
              )
              .animate()
              .fadeIn(duration: 400.ms)
              .slideY(begin: 0.2, end: 0, duration: 400.ms),
        ],
      ),
    );
  }
}

class _GameView extends StatelessWidget {
  final GamePhase phase;
  final HintExplanation? hint;
  final VoidCallback onDismissHint;
  final bool shimmer;

  const _GameView({
    this.shimmer = false,
    super.key,
    required this.phase,
    required this.hint,
    required this.onDismissHint,
  });

  // Rough heights of everything stacked with the board in portrait, used to
  // size the board so the whole screen always fits (no overflow on short or
  // wide windows).
  static const double _hudHeight = 62;
  static const double _deckHeight = 168;
  static const double _hintHeight = 96;
  static const double _gaps = 26;
  static const double _minBoard = 240;

  Widget _board(BuildContext context, double size) {
    final colors = context.appColors;
    return SizedBox(
          width: size,
          height: size,
          // Solid backing: highlighted cells are translucent, and the animated
          // backdrop must never show through the numbers. The soft glow makes
          // the board float above the theme's scenery.
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.background,
              boxShadow: [
                BoxShadow(
                  color: colors.primaryNeon.withValues(alpha: 0.18),
                  blurRadius: 28,
                ),
              ],
            ),
            child: Stack(
              children: [
                const SudokuBoard(),
                if (shimmer)
                  Positioned.fill(
                    child: BoardShimmer(color: colors.secondaryNeon),
                  ),
              ],
            ),
          ),
        )
        .animate(delay: 80.ms)
        .fadeIn(duration: 350.ms, curve: Curves.easeOut)
        .scale(
          begin: const Offset(0.94, 0.94),
          end: const Offset(1, 1),
          duration: 350.ms,
          curve: Curves.easeOut,
        );
  }

  Widget _hud() => const GameHud()
      .animate()
      .fadeIn(duration: 300.ms, curve: Curves.easeOut)
      .slideY(begin: -0.15, end: 0, duration: 300.ms, curve: Curves.easeOut);

  Widget _hintBanner() => AnimatedSize(
    duration: const Duration(milliseconds: 220),
    curve: Curves.easeOut,
    alignment: Alignment.topCenter,
    child: hint == null
        ? const SizedBox(width: double.infinity)
        : Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: HintBanner(
              key: ValueKey(hint),
              explanation: hint!,
              onDismiss: onDismissHint,
            ),
          ),
  );

  /// Undo/erase/hint/notes and the number pad on one frosted panel — the
  /// "control deck".
  Widget _deck(BuildContext context) {
    final colors = context.appColors;
    return Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 14),
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border.withValues(alpha: 0.8)),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [ActionButtons(), SizedBox(height: 14), NumberPad()],
          ),
        )
        .animate(delay: 160.ms)
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.15, end: 0, duration: 300.ms, curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, c) {
          // Landscape desktop/tablet: board on the left, controls beside it.
          final wide = c.maxWidth >= 720 && c.maxWidth > c.maxHeight * 1.15;
          if (wide) {
            final boardSize = math.min(c.maxHeight - 24, c.maxWidth - 420);
            return Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _board(context, boardSize),
                  const SizedBox(width: 28),
                  SizedBox(
                    width: 380,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _hud(),
                        const SizedBox(height: 8),
                        _hintBanner(),
                        const SizedBox(height: 8),
                        _deck(context),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          // Portrait: board as big as the space left after the HUD and
          // controls allows, capped for tablets. Scrolls only on tiny
          // screens where even the minimum board can't fit.
          final reserved =
              _hudHeight +
              _deckHeight +
              _gaps +
              (hint == null ? 0 : _hintHeight);
          final boardSize = math.max(
            _minBoard,
            math.min(math.min(c.maxWidth - 16, 560.0), c.maxHeight - reserved),
          );
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _hud(),
                      const SizedBox(height: 4),
                      _hintBanner(),
                      _board(context, boardSize),
                      const SizedBox(height: 14),
                      _deck(context),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
