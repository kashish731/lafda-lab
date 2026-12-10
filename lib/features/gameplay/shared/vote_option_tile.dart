import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/sticker_stamp.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../domain/models/player.dart';

/// Responsive 2-column expressive portrait voting board used by *Who's That?*
/// and *The Impostor* private pass-the-phone ballots.
///
/// Preserves per-candidate keys via `Key('$keyPrefix-${candidate.id}')`.
class VoteCandidateGrid extends StatelessWidget {
  const VoteCandidateGrid({
    super.key,
    required this.candidates,
    required this.selectedId,
    required this.keyPrefix,
    required this.onSelect,
    this.accentColor = AppColors.lime,
    this.ledgeColor = AppColors.limeLedge,
    this.stampLabel = 'PICKED',
  });

  final List<Player> candidates;
  final String? selectedId;
  final String keyPrefix;
  final ValueChanged<String> onSelect;
  final Color accentColor;
  final Color ledgeColor;
  final String stampLabel;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < candidates.length; i += 2) {
      final first = candidates[i];
      final second = i + 1 < candidates.length ? candidates[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(
            bottom: i + 2 < candidates.length ? AppSpacing.sm + 4 : 0,
          ),
          child: Row(
            children: [
              Expanded(
                child: _PortraitVoteCard(
                  key: Key('$keyPrefix-${first.id}'),
                  player: first,
                  selected: selectedId == first.id,
                  accentColor: accentColor,
                  ledgeColor: ledgeColor,
                  stampLabel: stampLabel,
                  onTap: () => onSelect(first.id),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 4),
              if (second != null)
                Expanded(
                  child: _PortraitVoteCard(
                    key: Key('$keyPrefix-${second.id}'),
                    player: second,
                    selected: selectedId == second.id,
                    accentColor: accentColor,
                    ledgeColor: ledgeColor,
                    stampLabel: stampLabel,
                    onTap: () => onSelect(second.id),
                  ),
                )
              else
                const Spacer(),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _PortraitVoteCard extends StatelessWidget {
  const _PortraitVoteCard({
    super.key,
    required this.player,
    required this.selected,
    required this.accentColor,
    required this.ledgeColor,
    required this.stampLabel,
    required this.onTap,
  });

  final Player player;
  final bool selected;
  final Color accentColor;
  final Color ledgeColor;
  final String stampLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.card + 2);
    final avatarTint = playerAvatarColor(player.avatarIndex);

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: TactilePress(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 4, top: 4),
              child: AnimatedContainer(
                width: double.infinity,
                duration: AppMotion.effectiveDuration(context, AppMotion.fast),
                curve: AppMotion.standardCurve,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: selected
                        ? [
                            accentColor.withValues(alpha: 0.28),
                            const Color(0xFF2B1C54),
                          ]
                        : [
                            avatarTint.withValues(alpha: 0.12),
                            AppColors.surfacePurple.withValues(alpha: 0.94),
                          ],
                  ),
                  border: Border.all(
                    color: selected
                        ? accentColor
                        : AppColors.outlineBright.withValues(alpha: 0.55),
                    width: selected ? 2.4 : 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: selected ? ledgeColor : const Color(0xAA090612),
                      offset: Offset(0, selected ? 4 : 3),
                      blurRadius: 0,
                    ),
                    if (selected)
                      BoxShadow(
                        color: accentColor.withValues(alpha: 0.36),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.card + 0.5),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        AppFeedbackScope.maybeRead(context)?.playSelect();
                        onTap();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm + 2,
                          vertical: AppSpacing.md,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedScale(
                              scale: selected ? 1.09 : 1.0,
                              duration: AppMotion.effectiveDuration(
                                context,
                                AppMotion.fast,
                              ),
                              curve: AppMotion.arcadeBounce,
                              child: PlayerAvatar(
                                nickname: player.nickname,
                                avatarIndex: player.avatarIndex,
                                size: 54,
                                highlighted: selected,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm + 2),
                            Text(
                              player.nickname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: selected
                                    ? AppColors.white
                                    : AppColors.warmCream,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (selected)
              Positioned(
                top: -3,
                right: 6,
                child: StickerStamp(
                  label: stampLabel,
                  backgroundColor: accentColor,
                  angle: 0.06,
                  fontSize: 9.5,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Large-touch-target single-row selectable player tile retained for compact
/// vertical lists (including Companion Mode).
class VoteOptionTile extends StatelessWidget {
  const VoteOptionTile({
    super.key,
    required this.player,
    required this.colorIndex,
    required this.selected,
    required this.onTap,
  });

  final Player player;
  final int colorIndex;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: TactilePress(
        child: AnimatedContainer(
          duration: AppMotion.effectiveDuration(context, AppMotion.fast),
          decoration: BoxDecoration(
            color: selected
                ? scheme.surfaceContainerHigh
                : scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: selected
                  ? AppColors.lime
                  : scheme.outlineVariant.withValues(alpha: 0.72),
              width: selected ? 2.2 : 1.15,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.lime.withValues(alpha: 0.24),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.card),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                AppFeedbackScope.maybeRead(context)?.playSelect();
                onTap();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm + 4,
                ),
                child: Row(
                  children: [
                    PlayerAvatar(
                      nickname: player.nickname,
                      avatarIndex: player.avatarIndex,
                      size: 40,
                      highlighted: selected,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        player.nickname,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selected
                          ? AppColors.lime
                          : scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
