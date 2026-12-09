import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../domain/models/play_mode.dart';

/// Selectable card for a [PlayMode]. Unavailable modes are visibly disabled.
class PlayModeOption extends StatelessWidget {
  const PlayModeOption({
    super.key,
    required this.mode,
    required this.selected,
    required this.onSelected,
  });

  final PlayMode mode;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = mode.isAvailable;
    final (title, description, icon) = switch (mode) {
      PlayMode.passThePhone => (
        'Pass the Phone',
        'One phone, passed around the room. 100% offline.',
        Icons.swap_horiz_rounded,
      ),
      PlayMode.everyoneHasAPhone => (
        'Everyone Has a Phone',
        'Each player joins a private room on their own phone over the same Wi-Fi or hotspot.',
        Icons.devices_rounded,
      ),
    };

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.62,
        child: TactilePress(
          enabled: enabled,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              color: selected
                  ? scheme.surfaceContainerHigh
                  : scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: selected
                    ? AppColors.electricPurple
                    : scheme.outline.withValues(alpha: 0.85),
                width: selected ? 2 : 1,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppColors.electricPurple.withValues(alpha: 0.18),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.card),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: enabled
                    ? () {
                        AppFeedbackScope.maybeRead(context)?.playSelect();
                        onSelected();
                      }
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color:
                              (selected
                                      ? AppColors.electricPurple
                                      : scheme.onSurfaceVariant)
                                  .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(AppRadius.sm + 2),
                        ),
                        child: Icon(
                          icon,
                          size: 24,
                          color: selected
                              ? AppColors.electricPurple
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: theme.textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              description,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            if (!enabled) ...[
                              const SizedBox(height: AppSpacing.sm),
                              const StatusBadge(
                                label: 'Coming in a later milestone',
                              ),
                            ] else if (mode == PlayMode.everyoneHasAPhone) ...[
                              const SizedBox(height: AppSpacing.sm),
                              const StatusBadge(
                                label: 'Local Wi-Fi · No account',
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (enabled)
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: selected
                              ? AppColors.electricPurple
                              : scheme.onSurfaceVariant,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
