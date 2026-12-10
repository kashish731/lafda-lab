import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/content_width.dart';
import '../../../core/widgets/stage_backdrop.dart';

/// Shared scaffold for active games with dedicated cinematic [StageTheme]
/// backdrops, frosted neon footer dock, and exit confirmation while in-round.
class GameplayScaffold extends StatelessWidget {
  const GameplayScaffold({
    super.key,
    required this.title,
    required this.body,
    this.bottomBar,
    this.actions,
    this.stage = StageTheme.hub,
    this.accentColor = AppColors.electricPurple,
    this.confirmExit = true,
  });

  final String title;
  final Widget body;
  final Widget? bottomBar;
  final List<Widget>? actions;
  final StageTheme stage;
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
      child: StageBackdrop(
        stage: stage,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            leading: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: IconButton(
                onPressed: () => _handleExitRequest(context),
                tooltip: 'Leave game',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.obsidian.withValues(alpha: 0.45),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
                ),
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: accentColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: accentColor.withValues(alpha: 0.8),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(child: Text(title, overflow: TextOverflow.ellipsis)),
              ],
            ),
            actions: actions,
          ),
          body: ContentWidth(child: body),
          bottomNavigationBar: bottomBar == null
              ? null
              : DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.obsidian.withValues(alpha: 0.84),
                    border: Border(
                      top: BorderSide(
                        color: accentColor.withValues(alpha: 0.42),
                        width: 1.2,
                      ),
                    ),
                  ),
                  child: SafeArea(child: ContentWidth(child: bottomBar!)),
                ),
        ),
      ),
    );
  }
}
