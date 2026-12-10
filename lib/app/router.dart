import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_motion.dart';
import '../domain/models/game_definition.dart';
import '../features/companion/companion_entry_screen.dart';
import '../features/companion/companion_lobby_screen.dart';
import '../features/game_library/game_library_screen.dart';
import '../features/gameplay/dare_roulette/dare_roulette_screen.dart';
import '../features/gameplay/impostor/impostor_screen.dart';
import '../features/gameplay/whos_that/whos_that_screen.dart';
import '../features/home/home_screen.dart';
import '../features/lobby/game_instructions_screen.dart';
import '../features/lobby/lobby_screen.dart';
import '../features/party_setup/party_setup_screen.dart';
import '../features/recap/night_recap_screen.dart';
import '../features/settings/settings_screen.dart';
import 'party_session_controller.dart';

/// Route paths for screens that exist in this build.
abstract final class AppRoutes {
  static const String home = '/';
  static const String games = '/games';
  static const String partySetup = '/party-setup';
  static const String lobby = '/lobby';
  static const String instructions = '/instructions';
  static const String playWhosThat = '/play/whos-that';
  static const String playDareRoulette = '/play/dare-roulette';
  static const String playImpostor = '/play/impostor';
  static const String companionHost = '/companion/host';
  static const String companionJoin = '/companion/join';
  static const String companionLobby = '/companion/lobby';
  static const String recap = '/recap';
  static const String settings = '/settings';
}

/// Maps a [GameId] to its active gameplay route.
String playRouteForGame(GameId id) => switch (id) {
  GameId.whosThat => AppRoutes.playWhosThat,
  GameId.dareRoulette => AppRoutes.playDareRoulette,
  GameId.impostor => AppRoutes.playImpostor,
};

enum _TransitionTier { utility, progression, gameStage }

CustomTransitionPage<void> _partyPage(
  GoRouterState state,
  Widget child, {
  _TransitionTier tier = _TransitionTier.utility,
  Color stageAccent = const Color(0xFFE9F56C),
}) {
  final duration = tier == _TransitionTier.gameStage
      ? AppMotion.gameEnter
      : AppMotion.pageTransition;
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: duration,
    reverseTransitionDuration: AppMotion.pageReverse,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      return switch (tier) {
        _TransitionTier.utility => () {
          final curved = CurvedAnimation(
            parent: animation,
            curve: AppMotion.standardCurve,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        }(),
        _TransitionTier.progression => () {
          final curved = CurvedAnimation(
            parent: animation,
            curve: AppMotion.standardCurve,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.06, 0),
                end: Offset.zero,
              ).animate(curved),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.975, end: 1.0).animate(curved),
                child: child,
              ),
            ),
          );
        }(),
        _TransitionTier.gameStage => () {
          final scaleCurve = CurvedAnimation(
            parent: animation,
            curve: AppMotion.arcadeBounce,
          );
          final slideCurve = CurvedAnimation(
            parent: animation,
            curve: AppMotion.standardCurve,
          );
          final fadeCurve = CurvedAnimation(
            parent: animation,
            curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
          );
          return Stack(
            fit: StackFit.passthrough,
            children: [
              FadeTransition(
                opacity: fadeCurve,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.05),
                    end: Offset.zero,
                  ).animate(slideCurve),
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: 0.90,
                      end: 1.0,
                    ).animate(scaleCurve),
                    child: child,
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: animation,
                builder: (_, _) {
                  final v = animation.value;
                  final flash = v < 0.35
                      ? (v / 0.35) * 0.22
                      : ((1.0 - v) / 0.65).clamp(0.0, 1.0) * 0.22;
                  if (flash <= 0.005) return const SizedBox.shrink();
                  return Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              stageAccent.withValues(alpha: flash),
                              const Color(0xFF8058E8)
                                  .withValues(alpha: flash * 0.55),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          );
        }(),
      };
    },
  );
}

/// Creates a fresh router wired to [sessionController].
///
/// A new instance per app keeps widget tests isolated.
GoRouter createRouter(PartySessionController sessionController) => GoRouter(
  initialLocation: AppRoutes.home,
  refreshListenable: sessionController,
  redirect: (context, state) {
    final location = state.matchedLocation;
    final requiresValidRoster =
        location == AppRoutes.lobby ||
        location == AppRoutes.instructions ||
        location.startsWith('/play/');
    if (requiresValidRoster && !sessionController.session.canEnterLobby) {
      return AppRoutes.partySetup;
    }
    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.home,
      pageBuilder: (context, state) => _partyPage(state, const HomeScreen()),
    ),
    GoRoute(
      path: AppRoutes.games,
      pageBuilder: (context, state) =>
          _partyPage(state, const GameLibraryScreen()),
    ),
    GoRoute(
      path: AppRoutes.partySetup,
      pageBuilder: (context, state) => _partyPage(
        state,
        const PartySetupScreen(),
        tier: _TransitionTier.progression,
      ),
    ),
    GoRoute(
      path: AppRoutes.lobby,
      pageBuilder: (context, state) => _partyPage(
        state,
        const LobbyScreen(),
        tier: _TransitionTier.progression,
      ),
    ),
    GoRoute(
      path: AppRoutes.instructions,
      pageBuilder: (context, state) => _partyPage(
        state,
        const GameInstructionsScreen(),
        tier: _TransitionTier.progression,
      ),
    ),
    GoRoute(
      path: AppRoutes.playWhosThat,
      pageBuilder: (context, state) => _partyPage(
        state,
        const WhosThatScreen(),
        tier: _TransitionTier.gameStage,
        stageAccent: const Color(0xFF8058E8),
      ),
    ),
    GoRoute(
      path: AppRoutes.playDareRoulette,
      pageBuilder: (context, state) => _partyPage(
        state,
        const DareRouletteScreen(),
        tier: _TransitionTier.gameStage,
        stageAccent: const Color(0xFFFF795F),
      ),
    ),
    GoRoute(
      path: AppRoutes.playImpostor,
      pageBuilder: (context, state) => _partyPage(
        state,
        const ImpostorScreen(),
        tier: _TransitionTier.gameStage,
        stageAccent: const Color(0xFF56D4C8),
      ),
    ),
    GoRoute(
      path: AppRoutes.companionHost,
      pageBuilder: (context, state) => _partyPage(
        state,
        const CompanionEntryScreen(mode: CompanionEntryMode.host),
      ),
    ),
    GoRoute(
      path: AppRoutes.companionJoin,
      pageBuilder: (context, state) => _partyPage(
        state,
        const CompanionEntryScreen(mode: CompanionEntryMode.join),
      ),
    ),
    GoRoute(
      path: AppRoutes.companionLobby,
      pageBuilder: (context, state) =>
          _partyPage(state, const CompanionLobbyScreen()),
    ),
    GoRoute(
      path: AppRoutes.recap,
      pageBuilder: (context, state) => _partyPage(
        state,
        const NightRecapScreen(),
        tier: _TransitionTier.progression,
      ),
    ),
    GoRoute(
      path: AppRoutes.settings,
      pageBuilder: (context, state) =>
          _partyPage(state, const SettingsScreen()),
    ),
  ],
);
