import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../domain/models/player.dart';
import '../../../../domain/models/prompts.dart';
import 'noir_dossier_widgets.dart';

/// Staged siren-lit accusation reveal shown after all private suspect votes are
/// locked. Conceals voter mappings, impostor identity, and the secret word
/// until the dedicated unmask transition.
class AccusationRevealView extends StatefulWidget {
  const AccusationRevealView({
    super.key,
    required this.tallies,
    required this.accusedPlayers,
    required this.wasTieVote,
    required this.playerCount,
  });

  final List<PlayerVoteTally> tallies;
  final List<Player> accusedPlayers;
  final bool wasTieVote;
  final int playerCount;

  @override
  State<AccusationRevealView> createState() => _AccusationRevealViewState();
}

class _AccusationRevealViewState extends State<AccusationRevealView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 820),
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
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accused = widget.accusedPlayers;
    final accusedIds = accused.map((p) => p.id).toSet();
    final names = accused.map((p) => p.nickname).join(' & ');
    final topVotes = widget.tallies.isEmpty ? 0 : widget.tallies.first.votes;
    final voteSummary = widget.wasTieVote
        ? 'DEADLOCKED AT $topVotes ${topVotes == 1 ? 'VOTE' : 'VOTES'} EACH'
        : '$topVotes OF ${widget.playerCount} VOTES POINT HERE';
    final primaryAccent = widget.wasTieVote
        ? AppColors.electricPurple
        : AppColors.coral;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final cardScale =
            0.93 +
            0.07 *
                Curves.easeOutBack
                    .transform((t / 0.55).clamp(0.0, 1.0))
                    .clamp(0.0, 1.03);
        final avatarScale =
            0.84 +
            0.16 *
                Curves.easeOutBack
                    .transform(((t - 0.10) / 0.50).clamp(0.0, 1.0))
                    .clamp(0.0, 1.04);
        final tallyFactor = ((t - 0.34) / 0.66).clamp(0.0, 1.0);
        final scan = t < 0.52 ? (t / 0.52) : 1.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Transform.scale(
              scale: cardScale,
              child: ArcadeSurface(
                accentColor: primaryAccent,
                borderWidth: 2.2,
                glowAlpha: 0.34,
                radius: AppRadius.card + 6,
                gradientColors: widget.wasTieVote
                    ? NoirPalette.violetDesk
                    : NoirPalette.crimsonCard,
                padding: EdgeInsets.zero,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: NoirDossierBackdropPainter(
                            accentColor: AppColors.coral,
                            secondaryColor: AppColors.electricPurple,
                            beamAlpha: 0.24,
                            dualBeams: widget.wasTieVote,
                            reticleCenter: const Alignment(0, -0.10),
                            reticleRadius: accused.length == 1 ? 58 : 74,
                            scanProgress: scan,
                          ),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        NoirHazardStripe(color: primaryAccent, height: 8),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.md + 4,
                            AppSpacing.lg,
                            AppSpacing.lg,
                          ),
                          child: Column(
                            children: [
                              Text(
                                'THE GROUP HAS MADE ITS DECISION.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: widget.wasTieVote
                                      ? AppColors.arcadeMint
                                      : AppColors.coral,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                  fontSize: 10,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              StickerStamp(
                                label: widget.wasTieVote
                                    ? 'DEADLOCKED'
                                    : 'HOT SEAT',
                                backgroundColor: primaryAccent,
                                textColor: widget.wasTieVote
                                    ? AppColors.warmCream
                                    : AppColors.obsidian,
                                icon: widget.wasTieVote
                                    ? Icons.balance_rounded
                                    : Icons.gavel_rounded,
                                fontSize: 10,
                              ),
                              const SizedBox(height: AppSpacing.md + 6),
                              if (accused.isNotEmpty) ...[
                                Transform.scale(
                                  scale: avatarScale,
                                  child: _AccusedShowcase(
                                    accused: accused,
                                    wasTieVote: widget.wasTieVote,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md + 4),
                              ],
                              Text(
                                widget.wasTieVote
                                    ? 'SPLIT VOTE: ${names.toUpperCase()}'
                                    : 'MOST SUSPECTED: ${names.toUpperCase()}!',
                                key: const Key('accusation-headline'),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm + 6,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.obsidian.withValues(
                                    alpha: 0.78,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  border: Border.all(
                                    color: primaryAccent.withValues(alpha: 0.7),
                                  ),
                                ),
                                child: Text(
                                  voteSummary,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.warmCream,
                                    fontSize: 9.6,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.7,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm + 2),
                              Text(
                                widget.wasTieVote
                                    ? 'No single suspect won a strict majority of votes.'
                                    : 'The room is pointing straight at $names. Ready to find '
                                          'out if you nailed it?',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.mutedCream,
                                  height: 1.4,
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
            ),
            const SizedBox(height: AppSpacing.md),
            NoirTallyBoard(
              title: 'SUSPECT VOTE BREAKDOWN',
              tallies: widget.tallies,
              maxPossibleVotes: widget.playerCount,
              highlightedPlayerIds: accusedIds,
              highlightBadgeLabel: widget.wasTieVote ? 'TIED' : 'HOT SEAT',
              revealFactor: tallyFactor,
            ),
          ],
        );
      },
    );
  }
}

class _AccusedShowcase extends StatelessWidget {
  const _AccusedShowcase({required this.accused, required this.wasTieVote});

  final List<Player> accused;
  final bool wasTieVote;

  @override
  Widget build(BuildContext context) {
    if (!wasTieVote || accused.length == 1) {
      final solo = accused.first;
      return Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.obsidian.withValues(alpha: 0.62),
          border: Border.all(color: AppColors.coral, width: 2.2),
          boxShadow: [
            BoxShadow(
              color: AppColors.coral.withValues(alpha: 0.44),
              blurRadius: 26,
            ),
          ],
        ),
        child: PlayerAvatar(
          nickname: solo.nickname,
          avatarIndex: solo.avatarIndex,
          size: 76,
          highlighted: true,
        ),
      );
    }

    if (accused.length == 2) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _TiedMugshot(player: accused[0], ringColor: AppColors.coral),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm + 2),
            child: Container(
              key: const Key('accusation-tie-vs-badge'),
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.coral, AppColors.electricPurple],
                ),
                border: Border.all(color: AppColors.warmCream, width: 1.8),
              ),
              child: Text(
                'VS',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          _TiedMugshot(player: accused[1], ringColor: AppColors.arcadeMint),
        ],
      );
    }

    return Wrap(
      key: const Key('accusation-tie-vs-badge'),
      spacing: AppSpacing.sm + 2,
      runSpacing: AppSpacing.sm,
      alignment: WrapAlignment.center,
      children: [
        for (var i = 0; i < accused.length; i++)
          _TiedMugshot(
            player: accused[i],
            ringColor: i.isEven ? AppColors.coral : AppColors.arcadeMint,
            size: 52,
          ),
      ],
    );
  }
}

class _TiedMugshot extends StatelessWidget {
  const _TiedMugshot({
    required this.player,
    required this.ringColor,
    this.size = 62,
  });

  final Player player;
  final Color ringColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.obsidian.withValues(alpha: 0.65),
        border: Border.all(color: ringColor, width: 2.0),
        boxShadow: [
          BoxShadow(color: ringColor.withValues(alpha: 0.34), blurRadius: 16),
        ],
      ),
      child: PlayerAvatar(
        nickname: player.nickname,
        avatarIndex: player.avatarIndex,
        size: size,
        highlighted: true,
      ),
    );
  }
}
