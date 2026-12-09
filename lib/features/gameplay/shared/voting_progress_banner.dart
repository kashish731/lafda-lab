import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Shared anonymous voting progress bar used by *Who's That?* and *The Impostor*.
///
/// Communicates how many secret ballots are locked without ever revealing
/// individual choices or partial totals.
class VotingProgressBanner extends StatelessWidget {
  const VotingProgressBanner({
    super.key,
    required this.lockedCount,
    required this.totalVoters,
    this.accentColor = AppColors.lime,
    this.trailingLabel = 'Private ballots',
  });

  final int lockedCount;
  final int totalVoters;
  final Color accentColor;
  final String trailingLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final progress = totalVoters > 0
        ? (lockedCount / totalVoters).clamp(0.0, 1.0)
        : 0.0;

    return Semantics(
      label: '$lockedCount of $totalVoters private votes locked',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadius.button),
          border: Border.all(color: scheme.outline.withValues(alpha: 0.7)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 15, color: accentColor),
                const SizedBox(width: AppSpacing.xs + 2),
                Expanded(
                  child: Text(
                    '$lockedCount OF $totalVoters VOTES LOCKED',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accentColor,
                    ),
                  ),
                ),
                Text(
                  trailingLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs + 2),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: scheme.surfaceContainerHigh,
                valueColor: AlwaysStoppedAnimation<Color>(accentColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
