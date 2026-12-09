import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Shared responsive visual countdown timer card used for optional verbal
/// phases (Who's That? defence timer & The Impostor discussion timer).
///
/// Purely visual — never accesses the microphone or records audio.
class CountdownTimerCard extends StatefulWidget {
  const CountdownTimerCard({
    super.key,
    required this.durationSeconds,
    this.valueKey,
    this.toggleKey,
    this.resetKey,
  });

  final int durationSeconds;
  final Key? valueKey;
  final Key? toggleKey;
  final Key? resetKey;

  @override
  State<CountdownTimerCard> createState() => _CountdownTimerCardState();
}

class _CountdownTimerCardState extends State<CountdownTimerCard> {
  Timer? _timer;
  late int _remaining = widget.durationSeconds;
  bool _running = false;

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
        AppFeedbackScope.maybeRead(context)?.playReveal();
      } else {
        setState(() => _remaining--);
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
    final scheme = theme.colorScheme;
    final progress = widget.durationSeconds > 0
        ? (_remaining / widget.durationSeconds).clamp(0.0, 1.0)
        : 0.0;
    final finished = _remaining == 0;
    final mins = _remaining ~/ 60;
    final secs = (_remaining % 60).toString().padLeft(2, '0');
    final formatted = '$mins:$secs';

    return Card(
      child: Padding(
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
                  label: finished
                      ? "Time's up"
                      : '$_remaining seconds remaining',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        color: finished ? AppColors.coral : AppColors.lime,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        finished ? "Time's up!" : formatted,
                        key: widget.valueKey,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: finished ? AppColors.coral : AppColors.lime,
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
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                      ),
                      onPressed: _toggleTimer,
                      icon: Icon(
                        _running
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 18,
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
