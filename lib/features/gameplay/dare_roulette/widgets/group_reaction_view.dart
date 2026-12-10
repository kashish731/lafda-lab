import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../core/widgets/tactile_press.dart';
import '../../../../domain/models/group_reaction.dart';
import '../../../../domain/models/player.dart';

/// Consistent vector arcade glyph mapped to each [GroupReaction] so buttons,
/// round-complete badges, and recap tallies stay crisp across every OEM font.
IconData groupReactionIcon(GroupReaction reaction) => switch (reaction) {
  GroupReaction.legendary => Icons.emoji_events_rounded,
  GroupReaction.iconic => Icons.local_fire_department_rounded,
  GroupReaction.chaotic => Icons.auto_awesome_rounded,
};

/// Accent swatch representing each [GroupReaction] on dark surfaces.
Color groupReactionAccent(GroupReaction reaction) => switch (reaction) {
  GroupReaction.legendary => AppColors.lime,
  GroupReaction.iconic => AppColors.coral,
  GroupReaction.chaotic => AppColors.flaskMagenta,
};

/// Tactile neon game-show soundboard shown after a dare is completed.
class GroupReactionView extends StatelessWidget {
  const GroupReactionView({
    super.key,
    required this.player,
    required this.onSelectReaction,
    required this.onSkipReaction,
  });

  final Player player;
  final ValueChanged<GroupReaction> onSelectReaction;
  final VoidCallback onSkipReaction;

  (List<Color>, Color, Color, Color, String) _paletteFor(
    GroupReaction reaction,
  ) => switch (reaction) {
    GroupReaction.legendary => (
      const [Color(0xFFF5FF96), AppColors.lime, Color(0xFFC8D832)],
      AppColors.obsidian,
      AppColors.limeLedge,
      AppColors.lime,
      'Hall-of-fame performance',
    ),
    GroupReaction.iconic => (
      const [Color(0xFFFF9B84), AppColors.coral, Color(0xFFDF3E6B)],
      AppColors.obsidian,
      AppColors.coralLedge,
      AppColors.coral,
      'Main-character delivery',
    ),
    GroupReaction.chaotic => (
      const [
        Color(0xFFA98AFF),
        AppColors.electricPurple,
        AppColors.flaskMagenta,
      ],
      AppColors.white,
      AppColors.purpleLedge,
      AppColors.flaskMagenta,
      'Pure unfiltered lafda',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArcadeSurface(
          accentColor: AppColors.lime,
          borderWidth: 1.8,
          glowAlpha: 0.26,
          gradientColors: const [
            Color(0xFF3E1954),
            Color(0xFF241038),
            Color(0xFF140822),
          ],
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.lime, width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.lime.withValues(alpha: 0.42),
                      blurRadius: 22,
                    ),
                  ],
                ),
                child: PlayerAvatar(
                  nickname: player.nickname,
                  avatarIndex: player.avatarIndex,
                  size: 68,
                  highlighted: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const StickerStamp(
                label: 'CROWD VERDICT',
                backgroundColor: AppColors.lime,
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              Text(
                'How did ${player.nickname} do?',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Smash the room reaction to lock the moment.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md + 6),
        for (final reaction in GroupReaction.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm + 6),
            child: _ReactionSoundboardPad(
              key: Key('reaction-${reaction.name}'),
              reaction: reaction,
              palette: _paletteFor(reaction),
              onTap: () {
                AppFeedbackScope.maybeRead(context)?.playReveal();
                onSelectReaction(reaction);
              },
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        Align(
          alignment: Alignment.center,
          child: TextButton(
            key: const Key('skip-reaction-button'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playButtonTap();
              onSkipReaction();
            },
            style: TextButton.styleFrom(
              foregroundColor: AppColors.warmCream.withValues(alpha: 0.78),
            ),
            child: const Text('Skip reaction'),
          ),
        ),
      ],
    );
  }
}

class _ReactionSoundboardPad extends StatelessWidget {
  const _ReactionSoundboardPad({
    super.key,
    required this.reaction,
    required this.palette,
    required this.onTap,
  });

  final GroupReaction reaction;
  final (List<Color>, Color, Color, Color, String) palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (colors, fg, ledge, glow, subtitle) = palette;
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.card + 3);

    return TactilePress(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.56),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: ledge,
                offset: const Offset(0, 5),
                blurRadius: 0,
              ),
              BoxShadow(
                color: glow.withValues(alpha: 0.30),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                child: Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 28,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withValues(alpha: 0.30),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md + 2,
                        vertical: AppSpacing.md - 1,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.obsidian.withValues(alpha: 0.20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.40),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              groupReactionIcon(reaction),
                              size: 26,
                              color: fg,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  reaction.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: fg,
                                    letterSpacing: 0.9,
                                    height: 1.1,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: fg.withValues(alpha: 0.78),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.obsidian.withValues(alpha: 0.18),
                            ),
                            child: Icon(
                              Icons.bolt_rounded,
                              size: 20,
                              color: fg,
                            ),
                          ),
                        ],
                      ),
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
