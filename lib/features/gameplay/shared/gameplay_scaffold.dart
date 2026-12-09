import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ambient_backdrop.dart';
import '../../../core/widgets/content_width.dart';

/// Shared scaffold for active games with ambient backdrop and accidental-back
/// exit confirmation while a round is in progress.
class GameplayScaffold extends StatelessWidget {
  const GameplayScaffold({
    super.key,
    required this.title,
    required this.body,
    this.bottomBar,
    this.actions,
    this.accentColor = AppColors.electricPurple,
    this.confirmExit = true,
  });

  final String title;
  final Widget body;
  final Widget? bottomBar;
  final List<Widget>? actions;
  final Color accentColor;
  final bool confirmExit;

  Future<void> _handleExitRequest(BuildContext context) async {
    AppFeedbackScope.maybeRead(context)?.playButtonTap();
    if (!confirmExit) {
      _leaveToLobby(context);
      return;
    }

    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave current game?'),
        content: const Text(
          'Your crew stays intact, so you can jump right into another game '
          'from the lobby.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep playing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Back to lobby'),
          ),
        ],
      ),
    );

    if ((shouldLeave ?? false) && context.mounted) {
      _leaveToLobby(context);
    }
  }

  void _leaveToLobby(BuildContext context) {
    context.go(AppRoutes.lobby);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleExitRequest(context);
      },
      child: AmbientBackdrop(
        accentColor: accentColor,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            leading: IconButton(
              onPressed: () => _handleExitRequest(context),
              tooltip: 'Leave game',
              icon: const Icon(Icons.close_rounded),
            ),
            title: Text(title),
            actions: actions,
          ),
          body: ContentWidth(child: body),
          bottomNavigationBar: bottomBar == null
              ? null
              : SafeArea(child: ContentWidth(child: bottomBar!)),
        ),
      ),
    );
  }
}
