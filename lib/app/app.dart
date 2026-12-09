import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/feedback/app_feedback.dart';
import '../core/theme/app_theme.dart';
import '../data/local/app_preferences_repository.dart';
import 'app_config.dart';
import 'app_feedback_scope.dart';
import 'companion_session_controller.dart';
import 'companion_session_scope.dart';
import 'night_recap_controller.dart';
import 'night_recap_scope.dart';
import 'party_session_controller.dart';
import 'party_session_scope.dart';
import 'router.dart';

/// Root widget: wires session state, feedback, theme, and routing.
class PartyGamesApp extends StatefulWidget {
  const PartyGamesApp({
    super.key,
    this.enablePlatformAudio = true,
    this.preferencesRepository,
  });

  /// Set to `false` in headless widget tests to avoid platform audio channels.
  final bool enablePlatformAudio;

  /// Optional override for local preference persistence in tests.
  final AppPreferencesRepository? preferencesRepository;

  @override
  State<PartyGamesApp> createState() => _PartyGamesAppState();
}

class _PartyGamesAppState extends State<PartyGamesApp>
    with WidgetsBindingObserver {
  late final AppPreferencesRepository _preferences =
      widget.preferencesRepository ?? SharedPreferencesRepository();
  late final PartySessionController _sessionController = PartySessionController(
    preferences: _preferences,
  );
  late final CompanionSessionController _companionController =
      CompanionSessionController();
  late final NightRecapController _recapController = NightRecapController(
    preferences: _preferences,
  );
  late final AppFeedbackController _feedbackController = AppFeedbackController(
    enablePlatformAudio: widget.enablePlatformAudio,
    preferences: _preferences,
  );
  late final GoRouter _router = createRouter(_sessionController);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _hydratePreferences();
  }

  Future<void> _hydratePreferences() async {
    final saved = await _preferences.load();
    if (!mounted) return;
    _feedbackController.hydrate(
      soundEnabled: saved.soundEnabled,
      hapticsEnabled: saved.hapticsEnabled,
    );
    _sessionController.hydratePreferences(
      mood: saved.defaultMood,
      dareCategory: saved.defaultDareCategory,
    );
    _recapController.hydrateFromJson(saved.nightRecapJson);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _feedbackController.stopAll();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    _feedbackController.dispose();
    _recapController.dispose();
    _companionController.dispose();
    _sessionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFeedbackScope(
      controller: _feedbackController,
      child: NightRecapScope(
        controller: _recapController,
        child: CompanionSessionScope(
          controller: _companionController,
          child: PartySessionScope(
            controller: _sessionController,
            child: MaterialApp.router(
              title: AppConfig.appName,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: AppTheme.initialThemeMode,
              routerConfig: _router,
            ),
          ),
        ),
      ),
    );
  }
}
