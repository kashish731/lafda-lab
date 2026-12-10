import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/game_card.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/sticker_stamp.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../data/local/game_catalog.dart';
import '../../../domain/models/night_recap.dart';

/// Inviting Night Recap vault preview card anchored at the end of Home's flow.
///
/// Reflects real local session history: encourages first-time groups to unlock
/// their hall of fame, or previews live game/round/crew stats and the most
/// recent memory highlight once at least one round has finished.
class HomeNightRecapCard extends StatelessWidget {
  const HomeNightRecapCard({
    super.key,
    required this.totalGames,
    required this.totalRounds,
    required this.crewCount,
    required this.latestEntry,
    required this.onOpenRecap,
  });

  final int totalGames;
  final int totalRounds;
  final int crewCount;
  final GameRecapEntry? latestEntry;
  final VoidCallback onOpenRecap;

  bool get _hasHistory => totalGames > 0 && latestEntry != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.card + 6);
    final accent = _hasHistory ? AppColors.lime : AppColors.flaskMagenta;

    return Semantics(
      button: true,
      label: _hasHistory
          ? 'Night Recap. $totalGames games, $totalRounds rounds played. Open recap.'
          : 'Night Recap. Your hall of fame starts tonight. Open recap vault.',
      child: TactilePress(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 4.5),
          child: Container(
            key: const Key('home-night-recap-card'),
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _hasHistory
                    ? const [
                        Color(0xFF33185F),
                        Color(0xFF4F1B68),
                        Color(0xFF1A112F),
                      ]
                    : const [
                        Color(0xFF281748),
                        Color(0xFF3A184F),
                        Color(0xFF170F29),
                      ],
              ),
              border: Border.all(
                color: accent.withValues(alpha: _hasHistory ? 0.85 : 0.62),
                width: _hasHistory ? 2.0 : 1.4,
              ),
              boxShadow: [
                const BoxShadow(
                  color: Color(0xFF090612),
                  offset: Offset(0, 4.5),
                  blurRadius: 0,
                ),
                AppShadows.neonGlow(
                  accent,
                  alpha: _hasHistory ? 0.30 : 0.20,
                  blur: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card + 4),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    AppFeedbackScope.maybeRead(context)?.playButtonTap();
                    onOpenRecap();
                  },
                  child: Stack(
                    children: [
                      // Soft glowing upper-right magenta/lime bloom orb.
                      Positioned(
                        top: -36,
                        right: -28,
                        child: IgnorePointer(
                          child: Container(
                            width: 148,
                            height: 148,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  accent.withValues(alpha: 0.34),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Subtle trophy silhouette watermark behind content.
                      Positioned(
                        right: 12,
                        bottom: -14,
                        child: ExcludeSemantics(
                          child: Icon(
                            Icons.emoji_events_rounded,
                            size: 92,
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.md + 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                _TrophyMedallion(active: _hasHistory),
                                const SizedBox(width: AppSpacing.sm + 4),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      StickerStamp(
                                        label: _hasHistory
                                            ? 'LIVE · $totalGames ${totalGames == 1 ? 'GAME' : 'GAMES'}'
                                            : 'PARTY VAULT',
                                        backgroundColor: _hasHistory
                                            ? AppColors.lime
                                            : AppColors.warmCream,
                                        fontSize: 9.4,
                                        angle: -0.02,
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        _hasHistory
                                            ? "Tonight's highlight reel"
                                            : 'Your hall of fame awaits',
                                        style: theme.textTheme.titleLarge
                                            ?.copyWith(
                                              color: AppColors.white,
                                              fontSize: 20,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm + 4),
                            if (_hasHistory) ...[
                              Row(
                                children: [
                                  _StatBox(
                                    value: '$totalGames',
                                    label: 'GAMES',
                                    accent: AppColors.lime,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  _StatBox(
                                    value: '$totalRounds',
                                    label: 'ROUNDS',
                                    accent: AppColors.coral,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  _StatBox(
                                    value: '$crewCount',
                                    label: 'CREW',
                                    accent: AppColors.arcadeMint,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm + 2),
                              _LatestMomentStrip(entry: latestEntry!),
                            ] else
                              Text(
                                'Finish any round to collect playful awards, wild highlights, and a copyable night summary.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.warmCream.withValues(
                                    alpha: 0.86,
                                  ),
                                  height: 1.38,
                                ),
                              ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                const Expanded(child: _AvatarPreviewStack()),
                                const SizedBox(width: AppSpacing.sm),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: _hasHistory
                                        ? AppGradients.buttonFace(
                                            AppGradients.limeButtonColors,
                                          )
                                        : null,
                                    color: _hasHistory
                                        ? null
                                        : AppColors.obsidian.withValues(
                                            alpha: 0.62,
                                          ),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.pill,
                                    ),
                                    border: Border.all(
                                      color: _hasHistory
                                          ? Colors.white.withValues(alpha: 0.65)
                                          : AppColors.warmCream.withValues(
                                              alpha: 0.36,
                                            ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _hasHistory
                                            ? 'VIEW RECAP'
                                            : 'OPEN VAULT',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              fontSize: 10.6,
                                              letterSpacing: 0.85,
                                              color: _hasHistory
                                                  ? AppColors.obsidian
                                                  : AppColors.warmCream,
                                            ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 14,
                                        color: _hasHistory
                                            ? AppColors.obsidian
                                            : AppColors.warmCream,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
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
      ),
    );
  }
}

class _TrophyMedallion extends StatelessWidget {
  const _TrophyMedallion({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final ring = active ? AppColors.lime : AppColors.flaskMagenta;
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: active
              ? AppGradients.limeButtonColors
              : const [AppColors.flaskMagenta, AppColors.electricPurple],
        ),
        border: Border.all(
          color: AppColors.warmCream.withValues(alpha: 0.88),
          width: 2,
        ),
        boxShadow: [
          AppShadows.stickerDrop,
          AppShadows.neonGlow(ring, alpha: 0.45, blur: 16, offset: Offset.zero),
        ],
      ),
      child: Icon(
        Icons.emoji_events_rounded,
        size: 27,
        color: active ? AppColors.obsidian : AppColors.white,
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.value,
    required this.label,
    required this.accent,
  });

  final String value;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.obsidian.withValues(alpha: 0.56),
          borderRadius: BorderRadius.circular(AppRadius.button - 2),
          border: Border.all(color: accent.withValues(alpha: 0.36)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                color: accent,
                fontSize: 20,
                fontFeatures: AppTextStyles.tabularFigures,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 9.2,
                color: AppColors.mutedCream,
                letterSpacing: 0.9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LatestMomentStrip extends StatelessWidget {
  const _LatestMomentStrip({required this.entry});

  final GameRecapEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = entry.gameId.accent;
    final gameTitle = gameById(entry.gameId).title;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 4,
        vertical: AppSpacing.sm + 1,
      ),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.52),
        borderRadius: BorderRadius.circular(AppRadius.sm + 2),
        border: Border(left: BorderSide(color: accent, width: 3.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'LAST PLAYED · ${gameTitle.toUpperCase()}',
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 9.4,
              color: accent,
              letterSpacing: 0.85,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sanitizeRecapHighlight(entry),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.warmCream,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarPreviewStack extends StatelessWidget {
  const _AvatarPreviewStack();

  static const _indices = [0, 1, 4, 3];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ExcludeSemantics(
          child: SizedBox(
            width: 28 + (_indices.length - 1) * 19.0,
            height: 28,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < _indices.length; i++)
                  Positioned(
                    left: i * 19.0,
                    child: PlayerAvatar(
                      nickname: playerAvatarNames[_indices[i]],
                      avatarIndex: _indices[i],
                      size: 26,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            'Saved on device',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(fontSize: 11.4, color: AppColors.mutedCream),
          ),
        ),
      ],
    );
  }
}
