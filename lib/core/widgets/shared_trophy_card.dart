import 'package:material_ui/material_ui.dart';

import '../../domain/models/player.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'arcade_surface.dart';
import 'player_avatar.dart';

/// Unified neon trophy award card used across *Who's That?*, *Dare Roulette*,
/// and *The Impostor* end-of-game recaps.
class SharedTrophyCard extends StatelessWidget {
  const SharedTrophyCard({
    super.key,
    required this.title,
    required this.recipientNames,
    required this.subtitle,
    required this.recipients,
    this.accentColor = AppColors.lime,
    this.icon = Icons.workspace_premium_rounded,
  });

  final String title;
  final String recipientNames;
  final String subtitle;
  final List<Player> recipients;
  final Color accentColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ArcadeSurface(
      accentColor: accentColor,
      borderWidth: 1.5,
      glowAlpha: 0.14,
      leftRailColor: accentColor,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accentColor.withValues(alpha: 0.34),
                  AppColors.electricPurple.withValues(alpha: 0.28),
                ],
              ),
              borderRadius: BorderRadius.circular(AppRadius.button),
              border: Border.all(color: accentColor.withValues(alpha: 0.7)),
            ),
            child: Icon(icon, color: accentColor, size: 24),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accentColor,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  recipientNames,
                  style: theme.textTheme.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (recipients.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.sm),
            Wrap(
              spacing: 4,
              children: [
                for (final recipient in recipients.take(2))
                  PlayerAvatar(
                    nickname: recipient.nickname,
                    avatarIndex: recipient.avatarIndex,
                    size: 34,
                    highlighted: true,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
