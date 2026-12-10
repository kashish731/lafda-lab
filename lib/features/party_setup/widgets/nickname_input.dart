import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../domain/models/party_rules.dart';

/// Expressive crew-addition composer: glowing draft avatar trigger, nickname
/// input, tactile `Add` button, and a 1-tap inline 8-mascot avatar rail.
class NicknameInput extends StatelessWidget {
  const NicknameInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.avatarIndex,
    required this.onTapAvatar,
    required this.onSubmit,
    this.onQuickSelectAvatar,
    this.errorText,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final int avatarIndex;
  final VoidCallback onTapAvatar;
  final ValueChanged<int>? onQuickSelectAvatar;
  final VoidCallback onSubmit;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final motion = AppMotion.effectiveDuration(context, AppMotion.fast);
    final safeIndex = avatarIndex.abs() % playerAvatarNames.length;
    final personaColor = playerAvatarColor(safeIndex);
    final personaName = playerAvatarNames[safeIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Tooltip(
                message: 'Choose avatar',
                child: InkWell(
                  onTap: enabled
                      ? () {
                          AppFeedbackScope.maybeRead(context)?.playSelect();
                          onTapAvatar();
                        }
                      : null,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedSwitcher(
                          duration: motion,
                          transitionBuilder: (child, anim) => ScaleTransition(
                            scale: CurvedAnimation(
                              parent: anim,
                              curve: AppMotion.arcadeBounce,
                            ),
                            child: child,
                          ),
                          child: KeyedSubtree(
                            key: ValueKey(safeIndex),
                            child: PlayerAvatar(
                              nickname: controller.text,
                              avatarIndex: safeIndex,
                              size: 46,
                              highlighted: enabled,
                            ),
                          ),
                        ),
                        if (enabled)
                          Positioned(
                            right: -2,
                            bottom: -2,
                            child: Container(
                              width: 19,
                              height: 19,
                              decoration: BoxDecoration(
                                color: AppColors.lime,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.obsidian,
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.autorenew_rounded,
                                size: 11.5,
                                color: AppColors.obsidian,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: TextField(
                key: const Key('nickname-field'),
                controller: controller,
                focusNode: focusNode,
                enabled: enabled,
                maxLength: PartyRules.maxNicknameLength,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                enableSuggestions: false,
                onEditingComplete: onSubmit,
                decoration: InputDecoration(
                  hintText: enabled ? 'Add a nickname' : 'Party is full',
                  errorText: errorText,
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              height: AppSizes.primaryButtonHeight,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: enabled
                      ? AppColors.lime.withValues(alpha: 0.16)
                      : null,
                  foregroundColor: enabled ? AppColors.lime : null,
                  side: enabled
                      ? const BorderSide(color: AppColors.lime, width: 1.5)
                      : null,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                ),
                onPressed: enabled ? onSubmit : null,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: const Text('Add'),
              ),
            ),
          ],
        ),
        if (enabled && onQuickSelectAvatar != null) ...[
          const SizedBox(height: AppSpacing.sm + 4),
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: personaColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    AppShadows.neonGlow(
                      personaColor,
                      alpha: 0.8,
                      blur: 6,
                      offset: Offset.zero,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'AVATAR · ${personaName.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 9.6,
                    letterSpacing: 1.0,
                    color: AppColors.mutedCream,
                  ),
                ),
              ),
              Text(
                'Tap to swap',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 10.8,
                  color: AppColors.subtleCream,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs + 3),
          LayoutBuilder(
            builder: (context, constraints) {
              const count = 8;
              final gap = constraints.maxWidth < 310 ? 4.0 : 6.0;
              final itemSize =
                  ((constraints.maxWidth - gap * (count - 1)) / count).clamp(
                    28.0,
                    42.0,
                  );
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < count; i++)
                    Semantics(
                      button: true,
                      selected: i == safeIndex,
                      label: 'Select ${playerAvatarNames[i]} avatar',
                      child: InkWell(
                        key: Key('quick-avatar-$i'),
                        onTap: () {
                          AppFeedbackScope.maybeRead(context)?.playSelect();
                          onQuickSelectAvatar!(i);
                        },
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: AnimatedScale(
                          scale: i == safeIndex ? 1.1 : 0.94,
                          duration: motion,
                          curve: AppMotion.arcadeBounce,
                          child: AnimatedOpacity(
                            opacity: i == safeIndex ? 1.0 : 0.68,
                            duration: motion,
                            child: PlayerAvatar(
                              nickname: playerAvatarNames[i],
                              avatarIndex: i,
                              size: itemSize,
                              highlighted: i == safeIndex,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}
