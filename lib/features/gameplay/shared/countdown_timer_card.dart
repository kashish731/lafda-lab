import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/arcade_surface.dart';

/// Shared responsive visual countdown timer card used for timed dares and
/// optional verbal phases (*Who's That?* defence timer & *The Impostor*
/// discussion timer).
///
/// Shifts to urgent Coral glow during the final 5 seconds and fires
/// [AppFeedbackController.playTimerBuzzer] on zero. Purely visual — never
/// accesses the microphone or records audio.
class CountdownTimerCard extends StatefulWidget {
  const CountdownTimerCard({
    super.key,
    required this.durationSeconds,
    this.cardKey,
    this.valueKey,
    this.toggleKey,
    this.resetKey,
    this.onFinished,
  });

  final int durationSeconds;
  final Key? cardKey;
  final Key? valueKey;
  final Key? toggleKey;
  final Key? resetKey;
  final VoidCallback? onFinished;

  @override
  State<CountdownTimerCard> createState() => _CountdownTimerCardState();
}

class _CountdownTimerCardState extends State<CountdownTimerCard> {
  Timer? _timer;
  late int _remaining = widget.durationSeconds;
  bool _running = false;

  @override
  void didUpdateWidget(covariant CountdownTimerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.durationSeconds != widget.durationSeconds) {
      _stopTimer();
      _remaining = widget.durationSeconds;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggleTimer() {
    if (_running) {
      _stopTimer();
      return;
    }
    if (_remaining <= 0) {
      _remaining = widget.durationSeconds;
    }
    AppFeedbackScope.maybeRead(context)?.playSelect();
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remaining <= 1) {
        _stopTimer();
        setState(() => _remaining = 0);
        AppFeedbackScope.maybeRead(context)?.playTimerBuzzer();
        widget.onFinished?.call();
      } else {
        setState(() => _remaining--);
        if (_remaining <= 5) {
          AppFeedbackScope.maybeRead(context)?.playSpinTick();
        }
      }
    });
  }

  void _resetTimer() {
    AppFeedbackScope.maybeRead(context)?.playButtonTap();
    _stopTimer();
    setState(() => _remaining = widget.durationSeconds);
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
    final progress = widget.durationSeconds > 0
        ? (_remaining / widget.durationSeconds).clamp(0.0, 1.0)
        : 0.0;
    final finished = _remaining == 0;
    final urgent = finished || (_running && _remaining <= 5);
    final accent = urgent ? AppColors.coral : AppColors.lime;
    final mins = _remaining ~/ 60;
    final secs = (_remaining % 60).toString().padLeft(2, '0');
    final formatted = '$mins:$secs';

    return ArcadeSurface(
      key: widget.cardKey,
      accentColor: _running || finished ? accent : AppColors.outlineBright,
      borderWidth: _running || finished ? 1.8 : 1.25,
      glowAlpha: urgent ? 0.28 : (_running ? 0.16 : 0.0),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              Semantics(
                liveRegion: true,
                label: finished ? "Time's up" : '$_remaining seconds remaining',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedScale(
                      scale:
                          urgent &&
                              _running &&
                              !MediaQuery.disableAnimationsOf(context) &&
                              _remaining.isOdd
                          ? 1.09
                          : 1.0,
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOutBack,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: accent.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Icon(
                          finished
                              ? Icons.alarm_on_rounded
                              : Icons.timer_rounded,
                          color: accent,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + 2),
                    Flexible(
                      child: Text(
                        finished ? "Time's up!" : formatted,
                        key: widget.valueKey,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: accent,
                          fontFeatures: AppTextStyles.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    key: widget.toggleKey,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accent,
                      side: BorderSide(
                        color: accent.withValues(alpha: 0.72),
                        width: 1.4,
                      ),
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                    ),
                    onPressed: _toggleTimer,
                    icon: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 140),
                      child: Icon(
                        _running
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        key: ValueKey(_running),
                        size: 18,
                      ),
                    ),
                    label: Text(_running ? 'Pause' : 'Start'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton(
                    key: widget.resetKey,
                    onPressed: _resetTimer,
                    tooltip: 'Reset timer',
                    icon: const Icon(Icons.replay_rounded, size: 20),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Container(
              height: 10,
              color: AppColors.obsidian.withValues(alpha: 0.78),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: progress),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                builder: (context, animatedProgress, bar) =>
                    FractionallySizedBox(
                      widthFactor: animatedProgress.clamp(0.0, 1.0),
                      alignment: Alignment.centerLeft,
                      child: bar,
                    ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    gradient: LinearGradient(
                      colors: urgent
                          ? const [AppColors.flaskMagenta, AppColors.coral]
                          : const [AppColors.arcadeMint, AppColors.lime],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
