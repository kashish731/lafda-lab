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

CustomTransitionPage<void> _partyPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: AppMotion.pageTransition,
    reverseTransitionDuration: AppMotion.pageReverse,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.standardCurve,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.035),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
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
      pageBuilder: (context, state) =>
          _partyPage(state, const PartySetupScreen()),
    ),
    GoRoute(
      path: AppRoutes.lobby,
      pageBuilder: (context, state) => _partyPage(state, const LobbyScreen()),
    ),
    GoRoute(
      path: AppRoutes.instructions,
      pageBuilder: (context, state) =>
          _partyPage(state, const GameInstructionsScreen()),
    ),
    GoRoute(
      path: AppRoutes.playWhosThat,
      pageBuilder: (context, state) =>
          _partyPage(state, const WhosThatScreen()),
    ),
    GoRoute(
      path: AppRoutes.playDareRoulette,
      pageBuilder: (context, state) =>
          _partyPage(state, const DareRouletteScreen()),
    ),
    GoRoute(
      path: AppRoutes.playImpostor,
      pageBuilder: (context, state) =>
          _partyPage(state, const ImpostorScreen()),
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
      pageBuilder: (context, state) =>
          _partyPage(state, const NightRecapScreen()),
    ),
    GoRoute(
      path: AppRoutes.settings,
      pageBuilder: (context, state) =>
          _partyPage(state, const SettingsScreen()),
    ),
  ],
);
