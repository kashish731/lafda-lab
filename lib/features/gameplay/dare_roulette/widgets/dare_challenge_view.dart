import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../domain/models/player.dart';
import '../../../../domain/models/prompts.dart';
import '../../../lobby/widgets/mood_option_card.dart';

/// Active performance screen shown after a player accepts their dare.
///
/// Displays a live countdown timer ONLY when [dare.hasTimer] is true.
class DareChallengeView extends StatefulWidget {
  const DareChallengeView({
    super.key,
    required this.player,
    required this.dare,
  });

  final Player player;
  final DarePrompt dare;

  @override
  State<DareChallengeView> createState() => _DareChallengeViewState();
}

class _DareChallengeViewState extends State<DareChallengeView> {
  Timer? _timer;
  late int _remainingSeconds;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.dare.durationSeconds ?? 0;
  }

  @override
  void didUpdateWidget(covariant DareChallengeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dare.id != widget.dare.id) {
      _stopTimer();
      _remainingSeconds = widget.dare.durationSeconds ?? 0;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggleTimer() {
    if (!widget.dare.hasTimer) return;
    if (_running) {
      _stopTimer();
      return;
    }
    if (_remainingSeconds <= 0) {
      _remainingSeconds = widget.dare.durationSeconds!;
    }
    AppFeedbackScope.maybeRead(context)?.playSelect();
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        _stopTimer();
        setState(() => _remainingSeconds = 0);
        AppFeedbackScope.maybeRead(context)?.playReveal();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _resetTimer() {
    if (!widget.dare.hasTimer) return;
    AppFeedbackScope.maybeRead(context)?.playButtonTap();
    _stopTimer();
    setState(() => _remainingSeconds = widget.dare.durationSeconds!);
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    if (_running && mounted) {
      setState(() => _running = false);
    } else {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = widget.dare.category.accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                PlayerAvatar(
                  nickname: widget.player.nickname,
                  avatarIndex: widget.player.avatarIndex,
                  size: 46,
                  highlighted: true,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'STAGE IS YOURS',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.lime,
                        ),
                      ),
                      Text(
                        '${widget.player.nickname} is up!',
                        style: theme.textTheme.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: accent.withValues(alpha: 0.65),
              width: 1.5,
            ),
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            widget.dare.text,
            style: theme.textTheme.headlineSmall?.copyWith(height: 1.32),
          ),
        ),
        if (widget.dare.hasTimer) ...[
          const SizedBox(height: AppSpacing.md),
          _ChallengeTimerPanel(
            totalSeconds: widget.dare.durationSeconds!,
            remainingSeconds: _remainingSeconds,
            running: _running,
            onToggle: _toggleTimer,
            onReset: _resetTimer,
          ),
        ],
      ],
    );
  }
}

class _ChallengeTimerPanel extends StatelessWidget {
  const _ChallengeTimerPanel({
    required this.totalSeconds,
    required this.remainingSeconds,
    required this.running,
    required this.onToggle,
    required this.onReset,
  });

  final int totalSeconds;
  final int remainingSeconds;
  final bool running;
  final VoidCallback onToggle;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final progress = totalSeconds > 0
        ? (remainingSeconds / totalSeconds).clamp(0.0, 1.0)
        : 0.0;
    final finished = remainingSeconds == 0;
    final formatted = '0:${remainingSeconds.toString().padLeft(2, '0')}';

    return Card(
      key: const Key('challenge-timer-panel'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  color: finished ? AppColors.coral : AppColors.lime,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  finished ? "Time's up!" : formatted,
                  key: const Key('challenge-timer-value'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: finished ? AppColors.coral : AppColors.lime,
                  ),
                ),
                const Spacer(),
                OutlinedButton.icon(
                  key: const Key('challenge-timer-toggle'),
                  onPressed: onToggle,
                  icon: Icon(
                    running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 18,
                  ),
                  label: Text(running ? 'Pause' : 'Start'),
                ),
                const SizedBox(width: AppSpacing.xs),
                IconButton(
                  key: const Key('challenge-timer-reset'),
                  onPressed: onReset,
                  tooltip: 'Reset timer',
                  icon: const Icon(Icons.replay_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: scheme.surfaceContainerHigh,
                valueColor: AlwaysStoppedAnimation<Color>(
                  finished ? AppColors.coral : AppColors.lime,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
