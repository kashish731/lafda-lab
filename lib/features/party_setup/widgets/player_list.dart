import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/arcade_surface.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../domain/models/player.dart';

/// Expressive 2-column player trading-card roster for Pass-the-Phone setup.
///
/// Newly joined players pop in with a bounded spring scale/hop transition and
/// subtle neon ring flash. Supports 3–8 players cleanly without scrolling across
/// tall single-column admin rows.
class PlayerList extends StatelessWidget {
  const PlayerList({
    super.key,
    required this.players,
    required this.hostPlayerId,
    required this.onEdit,
    required this.onRemove,
  });

  final List<Player> players;
  final String? hostPlayerId;
  final ValueChanged<Player> onEdit;
  final ValueChanged<Player> onRemove;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: AppMotion.effectiveDuration(context, AppMotion.standard),
      curve: AppMotion.standardCurve,
      alignment: Alignment.topCenter,
      child: players.isEmpty
          ? const _EmptyPlayers()
          : LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 560
                    ? 4
                    : (players.length >= 5 && constraints.maxWidth >= 300
                          ? 3
                          : 2);
                final gap = columns >= 3 ? 8.0 : AppSpacing.sm + 4;
                final tileWidth =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final (index, player) in players.indexed)
                      SizedBox(
                        width: tileWidth,
                        child: _AnimatedPlayerCard(
                          key: ValueKey('crew-card-${player.id}'),
                          seatNumber: index + 1,
                          player: player,
                          isHost: player.id == hostPlayerId,
                          compact: columns >= 3,
                          onEdit: () => onEdit(player),
                          onRemove: () => onRemove(player),
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }
}

class _AnimatedPlayerCard extends StatefulWidget {
  const _AnimatedPlayerCard({
    super.key,
    required this.seatNumber,
    required this.player,
    required this.isHost,
    required this.compact,
    required this.onEdit,
    required this.onRemove,
  });

  final int seatNumber;
  final Player player;
  final bool isHost;
  final bool compact;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  State<_AnimatedPlayerCard> createState() => _AnimatedPlayerCardState();
}

class _AnimatedPlayerCardState extends State<_AnimatedPlayerCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );

  @override
  void initState() {
    super.initState();
    _enter.forward();
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final card = _PlayerBadgeCard(
      key: Key('player-tile-${widget.player.id}'),
      seatNumber: widget.seatNumber,
      player: widget.player,
      isHost: widget.isHost,
      compact: widget.compact,
      onEdit: widget.onEdit,
      onRemove: widget.onRemove,
    );
    if (reducedMotion) return card;

    final accent = widget.isHost
        ? AppColors.lime
        : playerAvatarColor(widget.player.avatarIndex);

    return AnimatedBuilder(
      animation: _enter,
      child: card,
      builder: (context, child) {
        final raw = _enter.value;
        final pop = AppMotion.arcadeBounce.transform(raw).clamp(0.0, 1.06);
        final opacity = (raw * 2.4).clamp(0.0, 1.0);
        final flashAlpha = (1.0 - raw).clamp(0.0, 1.0) * 0.55;

        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, (1.0 - pop) * 18),
            child: Transform.scale(
              scale: 0.78 + 0.22 * pop,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.card + 4),
                  border: flashAlpha > 0.02
                      ? Border.all(
                          color: accent.withValues(alpha: flashAlpha),
                          width: 2.5,
                        )
                      : null,
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PlayerBadgeCard extends StatelessWidget {
  const _PlayerBadgeCard({
    super.key,
    required this.seatNumber,
    required this.player,
    required this.isHost,
    required this.compact,
    required this.onEdit,
    required this.onRemove,
  });

  final int seatNumber;
  final Player player;
  final bool isHost;
  final bool compact;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final avatarAccent = playerAvatarColor(player.avatarIndex);
    final accent = isHost ? AppColors.lime : avatarAccent;
    final persona =
        playerAvatarNames[player.avatarIndex.abs() % playerAvatarNames.length];
    final radius = BorderRadius.circular(AppRadius.card + 4);
    final fast = AppMotion.effectiveDuration(context, AppMotion.fast);

    return TactilePress(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: AnimatedContainer(
          duration: fast,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(
                  AppColors.surfacePurpleHigh,
                  avatarAccent,
                  isHost ? 0.24 : 0.16,
                )!,
                const Color(0xFF1A112C),
              ],
            ),
            border: Border.all(
              color: isHost
                  ? AppColors.lime
                  : avatarAccent.withValues(alpha: 0.56),
              width: isHost ? 2.1 : 1.3,
            ),
            boxShadow: [
              const BoxShadow(
                color: Color(0xFF090612),
                offset: Offset(0, 3.5),
                blurRadius: 0,
              ),
              AppShadows.neonGlow(
                accent,
                alpha: isHost ? 0.28 : 0.14,
                blur: isHost ? 18 : 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card + 2),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  AppFeedbackScope.maybeRead(context)?.playSelect();
                  onEdit();
                },
                child: Stack(
                  children: [
                    // Subtle neon glow orb centered behind the mascot sticker.
                    Positioned(
                      top: 10,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: IgnorePointer(
                          child: Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  avatarAccent.withValues(alpha: 0.34),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        compact ? 7 : 10,
                        compact ? 6 : 8,
                        compact ? 6 : 8,
                        compact ? 9 : 11,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: compact ? 4.5 : 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.obsidian.withValues(
                                    alpha: 0.65,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                ),
                                child: Text(
                                  '0$seatNumber',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: compact ? 8.0 : 8.8,
                                    color: accent,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              _CardIconAction(
                                tooltip: 'Edit ${player.nickname}',
                                icon: Icons.edit_rounded,
                                size: compact ? 23 : 27,
                                onTap: () {
                                  AppFeedbackScope.maybeRead(context)
                                      ?.playSelect();
                                  onEdit();
                                },
                              ),
                              SizedBox(width: compact ? 3 : 4),
                              _CardIconAction(
                                tooltip: 'Remove ${player.nickname}',
                                icon: Icons.close_rounded,
                                size: compact ? 23 : 27,
                                dangerHover: true,
                                onTap: () {
                                  AppFeedbackScope.maybeRead(context)
                                      ?.playButtonTap();
                                  onRemove();
                                },
                              ),
                            ],
                          ),
                          SizedBox(height: compact ? 4 : 6),
                          PlayerAvatar(
                            nickname: player.nickname,
                            avatarIndex: player.avatarIndex,
                            size: compact ? 46 : 54,
                            isHost: isHost,
                            highlighted: isHost,
                          ),
                          SizedBox(height: compact ? 6 : 8),
                          Text(
                            player.nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppColors.white,
                              fontSize: compact ? 13.5 : 15.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (isHost)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.lime,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                boxShadow: [AppShadows.stickerDrop],
                              ),
                              child: Text(
                                'HOST',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppColors.obsidian,
                                  fontSize: 8.2,
                                  letterSpacing: 0.85,
                                ),
                              ),
                            )
                          else
                            Text(
                              persona,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: compact ? 10.2 : 11.2,
                                color: avatarAccent.withValues(alpha: 0.92),
                                fontWeight: FontWeight.w700,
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

class _CardIconAction extends StatelessWidget {
  const _CardIconAction({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.size = 27,
    this.dangerHover = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool dangerHover;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.obsidian.withValues(alpha: 0.62),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: dangerHover ? 0.14 : 0.18),
            ),
          ),
          child: Icon(
            icon,
            size: size * 0.54,
            color: dangerHover
                ? AppColors.mutedCream
                : AppColors.warmCream.withValues(alpha: 0.9),
          ),
        ),
      ),
    );
  }
}

class _EmptyPlayers extends StatelessWidget {
  const _EmptyPlayers();

  static const _ghostSeats = [0, 1, 2];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ArcadeSurface(
      accentColor: AppColors.electricPurple,
      borderWidth: 1.35,
      glowAlpha: 0.14,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg + 6,
      ),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (i, avatarIndex) in _ghostSeats.indexed)
                  Transform.translate(
                    offset: Offset((i - 1) * -8.0, i == 1 ? -6.0 : 2.0),
                    child: Opacity(
                      opacity: i == 1 ? 0.95 : 0.62,
                      child: PlayerAvatar(
                        nickname: playerAvatarNames[avatarIndex],
                        avatarIndex: avatarIndex,
                        size: i == 1 ? 52 : 42,
                        isHost: i == 1,
                        highlighted: i == 1,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Your crew starts here',
            style: theme.textTheme.titleLarge?.copyWith(color: AppColors.white),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Add the first nickname above — they get the Host crown.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.mutedCream,
            ),
          ),
        ],
      ),
    );
  }
}
