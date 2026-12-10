import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/game_card.dart';
import '../../../core/widgets/sticker_stamp.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../domain/models/game_definition.dart';

/// High-impact Home game-discovery marquee card with seamlessly feathered
/// full-bleed poster artwork, game-specific neon border glow, interactive
/// press & hover response, clear [selected] state, and a tactile 3D play puck.
class HomeGameCard extends StatefulWidget {
  const HomeGameCard({
    super.key,
    required this.game,
    required this.onTap,
    this.selected = false,
    this.indexBadge,
    this.statusPillLabel,
  });

  final GameDefinition game;
  final VoidCallback onTap;
  final bool selected;
  final String? indexBadge;
  final String? statusPillLabel;

  @override
  State<HomeGameCard> createState() => _HomeGameCardState();
}

class _HomeGameCardState extends State<HomeGameCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final selected = widget.selected;
    final accent = game.id.accent;
    final posterRamp = game.id.posterGradient;
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final radius = BorderRadius.circular(AppRadius.card + 6);
    final fast = AppMotion.effectiveDuration(context, AppMotion.fast);

    final badgeText = selected
        ? (widget.statusPillLabel ?? 'SELECTED')
        : widget.statusPillLabel;

    return Semantics(
      button: true,
      selected: selected,
      label: '${game.title}. ${game.tagline}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: TactilePress(
          child: AnimatedScale(
            scale: _hovered ? 1.01 : 1.0,
            duration: fast,
            curve: AppMotion.standardCurve,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: AnimatedContainer(
                key: Key('home-game-${game.id.name}'),
                duration: AppMotion.effectiveDuration(
                  context,
                  AppMotion.standard,
                ),
                curve: AppMotion.standardCurve,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  color: posterRamp.first,
                  border: Border.all(
                    color: selected
                        ? accent
                        : accent.withValues(alpha: _hovered ? 0.86 : 0.48),
                    width: selected ? 2.4 : 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: selected
                          ? game.id.ledgeColor
                          : const Color(0xFF090612),
                      offset: Offset(0, selected ? 5 : 4),
                      blurRadius: 0,
                    ),
                    AppShadows.neonGlow(
                      accent,
                      alpha: selected ? 0.40 : (_hovered ? 0.28 : 0.16),
                      blur: selected ? 28 : 18,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.card + 4),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        AppFeedbackScope.maybeRead(context)?.playSelect();
                        widget.onTap();
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Seamless full-bleed poster stage.
                          SizedBox(
                            height: 178,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        posterRamp.first,
                                        posterRamp[1].withValues(alpha: 0.92),
                                        posterRamp.last.withValues(alpha: 0.72),
                                      ],
                                    ),
                                  ),
                                ),
                                // Feathered poster art anchored cleanly to the right
                                // with zero visible vertical seam edge.
                                Positioned.fill(
                                  child: ShaderMask(
                                    blendMode: BlendMode.dstIn,
                                    shaderCallback: (rect) =>
                                        const LinearGradient(
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                          colors: [
                                            Colors.transparent,
                                            Colors.transparent,
                                            Color(0x99FFFFFF),
                                            Colors.white,
                                          ],
                                          stops: [0.0, 0.24, 0.48, 0.72],
                                        ).createShader(rect),
                                    child: Image.asset(
                                      game.id.posterAsset,
                                      fit: BoxFit.cover,
                                      alignment: const Alignment(0.88, 0.0),
                                      filterQuality: FilterQuality.medium,
                                      errorBuilder: (_, _, _) => Align(
                                        alignment: const Alignment(0.76, 0.0),
                                        child: Icon(
                                          game.id.icon,
                                          size: 96,
                                          color: accent.withValues(alpha: 0.28),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // Bottom grounding veil + hairline top inner sheen.
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.white.withValues(alpha: 0.08),
                                        Colors.transparent,
                                        AppColors.obsidian.withValues(
                                          alpha: 0.78,
                                        ),
                                      ],
                                      stops: const [0.0, 0.14, 1.0],
                                    ),
                                  ),
                                ),
                                // Thin luminous left edge bar anchoring the game accent.
                                Positioned(
                                  top: 16,
                                  bottom: 16,
                                  left: 0,
                                  child: Container(
                                    width: selected ? 4.5 : 3.2,
                                    decoration: BoxDecoration(
                                      color: accent,
                                      borderRadius:
                                          const BorderRadius.horizontal(
                                            right: Radius.circular(
                                              AppRadius.pill,
                                            ),
                                          ),
                                      boxShadow: [
                                        AppShadows.neonGlow(
                                          accent,
                                          alpha: 0.75,
                                          blur: 10,
                                          offset: Offset.zero,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                // Top stamp row & crisp left-column headline lockup.
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSpacing.md + 2,
                                    AppSpacing.sm + 6,
                                    AppSpacing.md,
                                    AppSpacing.md,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Row(
                                              children: [
                                                if (widget.indexBadge !=
                                                    null) ...[
                                                  Text(
                                                    widget.indexBadge!,
                                                    style: textTheme.labelSmall
                                                        ?.copyWith(
                                                          fontSize: 10,
                                                          color: accent
                                                              .withValues(
                                                                alpha: 0.92,
                                                              ),
                                                          letterSpacing: 1.0,
                                                        ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                ],
                                                Flexible(
                                                  child: StickerStamp(
                                                    label: game.id.stampLabel,
                                                    backgroundColor:
                                                        game.id.stampColor,
                                                    fontSize: 9.8,
                                                    angle: -0.025,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (badgeText != null)
                                            const SizedBox(width: 8),
                                          if (badgeText != null)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 9,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: selected
                                                    ? accent
                                                    : AppColors.obsidian
                                                          .withValues(
                                                            alpha: 0.72,
                                                          ),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      AppRadius.pill,
                                                    ),
                                                border: Border.all(
                                                  color: selected
                                                      ? AppColors.obsidian
                                                      : accent.withValues(
                                                          alpha: 0.72,
                                                        ),
                                                ),
                                                boxShadow: selected
                                                    ? [AppShadows.stickerDrop]
                                                    : null,
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  if (selected) ...[
                                                    Icon(
                                                      Icons.check_rounded,
                                                      size: 12,
                                                      color:
                                                          accent.computeLuminance() >
                                                              0.36
                                                          ? AppColors.obsidian
                                                          : AppColors.white,
                                                    ),
                                                    const SizedBox(width: 3),
                                                  ],
                                                  Text(
                                                    badgeText,
                                                    style: textTheme.labelSmall?.copyWith(
                                                      fontSize: 9.2,
                                                      letterSpacing: 0.85,
                                                      color: selected
                                                          ? (accent.computeLuminance() >
                                                                    0.36
                                                                ? AppColors
                                                                      .obsidian
                                                                : AppColors.white)
                                                          : AppColors.warmCream,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                      const Spacer(),
                                      FractionallySizedBox(
                                        widthFactor: 0.60,
                                        alignment: Alignment.centerLeft,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              game.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: textTheme.headlineMedium
                                                  ?.copyWith(
                                                    fontSize: 26,
                                                    height: 1.06,
                                                    color: AppColors.white,
                                                    shadows: const [
                                                      Shadow(
                                                        color: Color(
                                                          0xE6090612,
                                                        ),
                                                        offset: Offset(0, 3),
                                                        blurRadius: 8,
                                                      ),
                                                    ],
                                                  ),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              game.tagline,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: textTheme.bodySmall
                                                  ?.copyWith(
                                                    fontSize: 13,
                                                    height: 1.3,
                                                    color: AppColors.warmCream
                                                        .withValues(
                                                          alpha: 0.94,
                                                        ),
                                                    shadows: const [
                                                      Shadow(
                                                        color: Color(
                                                          0xD8090612,
                                                        ),
                                                        offset: Offset(0, 1.5),
                                                        blurRadius: 5,
                                                      ),
                                                    ],
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Grounded dark glass spec footer & 3D neon play puck.
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.obsidian.withValues(alpha: 0.92),
                              border: Border(
                                top: BorderSide(
                                  color: accent.withValues(
                                    alpha: selected ? 0.45 : 0.2,
                                  ),
                                ),
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm + 3,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: AppSpacing.xs + 3,
                                    runSpacing: AppSpacing.xs,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      _MetaChip(
                                        label: game.id.highlightTag,
                                        accent: accent,
                                        filled: true,
                                      ),
                                      _MetaChip(
                                        icon: Icons.groups_rounded,
                                        label:
                                            '${game.minPlayers}–${game.maxPlayers}',
                                        accent: AppColors.mutedCream,
                                      ),
                                      Text(
                                        game.id.secondaryMeta,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: AppColors.mutedCream,
                                          fontSize: 11.8,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm + 5,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: AppGradients.neonMeter(
                                      selected ? accent : game.id.stampColor,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.pill,
                                    ),
                                    boxShadow: [
                                      const BoxShadow(
                                        color: Color(0xB8090612),
                                        offset: Offset(0, 2.5),
                                        blurRadius: 0,
                                      ),
                                      AppShadows.neonGlow(
                                        selected ? accent : game.id.stampColor,
                                        alpha: 0.42,
                                        blur: 12,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'PLAY',
                                        style: textTheme.labelSmall?.copyWith(
                                          fontSize: 10.5,
                                          letterSpacing: 0.9,
                                          color:
                                              (selected
                                                          ? accent
                                                          : game.id.stampColor)
                                                      .computeLuminance() >
                                                  0.36
                                              ? AppColors.obsidian
                                              : AppColors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Icon(
                                        Icons.play_arrow_rounded,
                                        size: 14,
                                        color:
                                            (selected
                                                        ? accent
                                                        : game.id.stampColor)
                                                    .computeLuminance() >
                                                0.36
                                            ? AppColors.obsidian
                                            : AppColors.white,
                                      ),
                                    ],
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
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.label,
    required this.accent,
    this.icon,
    this.filled = false,
  });

  final String label;
  final Color accent;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: filled
            ? accent.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: filled
              ? accent.withValues(alpha: 0.56)
              : Colors.white.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: accent),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: filled ? accent : AppColors.warmCream,
                fontSize: 11.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
