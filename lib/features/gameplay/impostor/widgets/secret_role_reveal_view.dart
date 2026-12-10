import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../domain/models/player.dart';
import 'noir_dossier_widgets.dart';

/// Top-secret neo-noir dossier card shown privately to one player at a time.
///
/// Regular players see the secret word and category. The impostor sees ONLY the
/// category and contextual hint — never the secret word. Uses a bounded UV
/// scanner unseal sweep on mount (skipped under reduced-motion settings).
class SecretRoleRevealView extends StatefulWidget {
  const SecretRoleRevealView({
    super.key,
    required this.player,
    required this.isImpostor,
    required this.category,
    required this.secretOrHint,
    required this.onSkipWord,
  });

  final Player player;
  final bool isImpostor;
  final String category;
  final String secretOrHint;
  final VoidCallback onSkipWord;

  @override
  State<SecretRoleRevealView> createState() => _SecretRoleRevealViewState();
}

class _SecretRoleRevealViewState extends State<SecretRoleRevealView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant SecretRoleRevealView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.player.id != widget.player.id ||
        oldWidget.secretOrHint != widget.secretOrHint ||
        oldWidget.isImpostor != widget.isImpostor) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isImpostor = widget.isImpostor;
    final accent = isImpostor ? AppColors.coral : AppColors.lime;
    final secondary = isImpostor ? AppColors.warmAmber : AppColors.arcadeMint;
    final protocols = isImpostor
        ? const [
            'Listen to early clues before locking in your story.',
            'Mirror the room’s specificity so you blend right in.',
          ]
        : const [
            'Drop one short verbal clue that proves you know it.',
            'Stay subtle — never hand the exact word to The Impostor.',
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            final scale =
                0.94 + 0.06 * Curves.easeOutBack.transform(t).clamp(0.0, 1.04);
            final intelOpacity = Curves.easeOut.transform(
              ((t - 0.14) / 0.56).clamp(0.0, 1.0),
            );
            final intelOffsetY = (1.0 - intelOpacity) * 8.0;
            final scan = t < 0.92 ? (t / 0.92) : 1.0;

            return Transform.scale(
              scale: scale,
              child: ArcadeSurface(
                key: const Key('secret-role-card'),
                accentColor: accent,
                borderWidth: 2.2,
                glowAlpha: 0.34,
                radius: AppRadius.card + 6,
                padding: EdgeInsets.zero,
                gradientColors: isImpostor
                    ? NoirPalette.crimsonCard
                    : NoirPalette.crewCard,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: NoirDossierBackdropPainter(
                            accentColor: accent,
                            secondaryColor: secondary,
                            beamAlpha: 0.20,
                            reticleCenter: isImpostor
                                ? const Alignment(0, 0.04)
                                : const Alignment(0, -0.02),
                            reticleRadius: 68,
                            scanProgress: scan,
                          ),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        NoirHazardStripe(color: accent, height: 8),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: accent.withValues(alpha: 0.8),
                                        width: 1.6,
                                      ),
                                    ),
                                    child: PlayerAvatar(
                                      nickname: widget.player.nickname,
                                      avatarIndex: widget.player.avatarIndex,
                                      size: 50,
                                      highlighted: true,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm + 4),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              isImpostor
                                                  ? Icons.gpp_maybe_rounded
                                                  : Icons.verified_user_rounded,
                                              size: 12,
                                              color: accent,
                                            ),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                'TOP SECRET · FOR ${widget.player.nickname.toUpperCase()} ONLY',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color: accent,
                                                      fontSize: 9.6,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      letterSpacing: 0.7,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          isImpostor
                                              ? "YOU'RE THE IMPOSTOR."
                                              : "YOU'RE IN THE CLEAR.",
                                          key: const Key('role-headline'),
                                          style: theme.textTheme.titleLarge
                                              ?.copyWith(
                                                color: accent,
                                                fontWeight: FontWeight.w900,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              SizedBox(
                                width: double.infinity,
                                child: Wrap(
                                  spacing: AppSpacing.sm,
                                  runSpacing: AppSpacing.xs + 2,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    StickerStamp(
                                      label: isImpostor
                                          ? 'CLASSIFIED BRIEF'
                                          : 'CREW CLEARANCE',
                                      backgroundColor: accent,
                                      outlined: isImpostor,
                                      icon: isImpostor
                                          ? Icons.warning_amber_rounded
                                          : Icons.check_circle_rounded,
                                      fontSize: 9.5,
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.sm + 4,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.obsidian.withValues(
                                          alpha: 0.80,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.pill,
                                        ),
                                        border: Border.all(
                                          color: AppColors.arcadeMint
                                              .withValues(alpha: 0.58),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons
                                                .label_important_outline_rounded,
                                            size: 12,
                                            color: AppColors.arcadeMint,
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              'CATEGORY · ${widget.category.toUpperCase()}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: AppColors.arcadeMint,
                                                    fontSize: 9.8,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md + 4),
                              Transform.translate(
                                offset: Offset(0, intelOffsetY),
                                child: Opacity(
                                  opacity: intelOpacity,
                                  child: _ClassifiedIntelVault(
                                    isImpostor: isImpostor,
                                    accent: accent,
                                    secretOrHint: widget.secretOrHint,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md + 2),
                              Container(
                                padding: const EdgeInsets.all(
                                  AppSpacing.sm + 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.obsidian.withValues(
                                    alpha: 0.50,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.button - 2,
                                  ),
                                  border: Border.all(
                                    color: accent.withValues(alpha: 0.24),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isImpostor
                                          ? 'COVER PROTOCOL'
                                          : 'FIELD PROTOCOL',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: secondary,
                                            fontSize: 9.2,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.9,
                                          ),
                                    ),
                                    const SizedBox(height: AppSpacing.xs + 3),
                                    for (var i = 0; i < protocols.length; i++)
                                      Padding(
                                        padding: EdgeInsets.only(
                                          bottom: i == 0 ? 5 : 0,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '0${i + 1}',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: accent.withValues(
                                                      alpha: 0.85,
                                                    ),
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                protocols[i],
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color:
                                                          AppColors.mutedCream,
                                                      height: 1.35,
                                                    ),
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
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm + 2),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            key: const Key('skip-word-redeal-button'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.mutedCream,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 4,
                vertical: AppSpacing.xs + 2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                side: BorderSide(
                  color: AppColors.outlineDark.withValues(alpha: 0.85),
                ),
              ),
              backgroundColor: AppColors.obsidian.withValues(alpha: 0.55),
              textStyle: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
            onPressed: widget.onSkipWord,
            icon: const Icon(Icons.skip_next_rounded, size: 16),
            label: const Text('Skip word & redeal'),
          ),
        ),
      ],
    );
  }
}

class _ClassifiedIntelVault extends StatelessWidget {
  const _ClassifiedIntelVault({
    required this.isImpostor,
    required this.accent,
    required this.secretOrHint,
  });

  final bool isImpostor;
  final Color accent;
  final String secretOrHint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedContainer(
      duration: AppMotion.effectiveDuration(context, AppMotion.fast),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + 4,
        vertical: AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isImpostor
              ? [const Color(0xDD1A0812), const Color(0xEE0B050D)]
              : [const Color(0xDD0C1A1C), const Color(0xEE080B14)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.button + 4),
        border: Border.all(color: accent.withValues(alpha: 0.82), width: 1.8),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: 0.22), blurRadius: 22),
        ],
      ),
      child: Column(
        crossAxisAlignment: isImpostor
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Text(
            isImpostor
                ? "You don't know the secret word. Blend in."
                : 'YOUR SECRET WORD IS...',
            textAlign: isImpostor ? TextAlign.start : TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.mutedCream,
              fontSize: 10.2,
              letterSpacing: 0.9,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          if (isImpostor) ...[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.psychology_alt_rounded,
                  size: 14,
                  color: AppColors.coral,
                ),
                const SizedBox(width: 5),
                Text(
                  'CONTEXTUAL HINT',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.coral,
                    fontSize: 9.8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.9,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs + 2),
            Text(
              secretOrHint,
              key: const Key('impostor-hint-text'),
              style: theme.textTheme.titleLarge?.copyWith(
                color: AppColors.white,
                height: 1.3,
              ),
            ),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.bolt_rounded, color: AppColors.lime, size: 30),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    secretOrHint,
                    key: const Key('secret-word-text'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displayMedium?.copyWith(
                      color: AppColors.lime,
                      fontSize: 30,
                      height: 1.12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            Text(
              'DECLASSIFIED · MEMORISE BEFORE HIDING',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.arcadeMint.withValues(alpha: 0.8),
                fontSize: 8.6,
                letterSpacing: 0.9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
