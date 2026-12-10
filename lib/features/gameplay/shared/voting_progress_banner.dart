import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Shared anonymous voting padlock bar used by *Who's That?* and *The Impostor*.
///
/// Communicates how many secret ballots are locked via glowing padlock slots
/// without ever exposing individual choices or partial totals.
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
    final allLocked = totalVoters > 0 && lockedCount >= totalVoters;

    return Semantics(
      label: '$lockedCount of $totalVoters private votes locked',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 3,
        ),
        decoration: BoxDecoration(
          color: AppColors.obsidian.withValues(alpha: 0.68),
          borderRadius: BorderRadius.circular(AppRadius.button + 2),
          border: Border.all(
            color: allLocked
                ? accentColor.withValues(alpha: 0.82)
                : AppColors.outlineBright.withValues(alpha: 0.6),
            width: allLocked ? 1.5 : 1.15,
          ),
          boxShadow: allLocked
              ? [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.24),
                    blurRadius: 14,
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  allLocked ? Icons.verified_rounded : Icons.lock_rounded,
                  size: 15,
                  color: accentColor,
                ),
                const SizedBox(width: 6),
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
                    fontSize: 11.8,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (var i = 0; i < totalVoters; i++) ...[
                  if (i > 0) const SizedBox(width: 5),
                  Expanded(
                    child: Container(
                      height: 22,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.sm - 2),
                        color: i < lockedCount
                            ? accentColor.withValues(alpha: 0.22)
                            : Colors.white.withValues(alpha: 0.06),
                        border: Border.all(
                          color: i < lockedCount
                              ? accentColor.withValues(alpha: 0.85)
                              : Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Icon(
                        i < lockedCount
                            ? Icons.lock_rounded
                            : Icons.lock_open_rounded,
                        size: 12,
                        color: i < lockedCount
                            ? accentColor
                            : AppColors.subtleCream,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
