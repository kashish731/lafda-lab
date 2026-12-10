import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../domain/models/impostor_models.dart';
import '../../../../domain/models/player.dart';
import '../../shared/countdown_timer_card.dart';
import 'clue_round_view.dart';
import 'noir_dossier_widgets.dart';

/// Post-clue neo-noir interrogation room and group debate phase.
///
/// Combines the shared visual countdown timer, optional tap-to-grill verbal
/// prompts (echoing any logged clue notes for that player), and lightweight
/// local-only suspicion flags. Purely in-person — never uses microphone or
/// audio recording, and never biases private voting ballots.
class DiscussionView extends StatefulWidget {
  const DiscussionView({
    super.key,
    required this.category,
    required this.players,
    required this.clueTurns,
    required this.durationSeconds,
    required this.onSkipWord,
  });

  final String category;
  final List<Player> players;
  final List<ImpostorClueTurn> clueTurns;
  final int durationSeconds;
  final VoidCallback onSkipWord;

  @override
  State<DiscussionView> createState() => _DiscussionViewState();
}

class _DiscussionViewState extends State<DiscussionView> {
  static const List<String> _interrogationPrompts = [
    'Why did you choose that clue?',
    'What made you think of that word?',
    'Explain your last answer without giving the word away.',
    'Who else sounded suspicious to you, and why?',
  ];

  Player? _spotlightPlayer;
  int _promptIndex = 0;
  bool _timerExpired = false;
  final Set<String> _suspectedIds = <String>{};

  void _grillPlayer(Player player) {
    AppFeedbackScope.maybeRead(context)?.playSelect();
    setState(() {
      if (_spotlightPlayer?.id == player.id) {
        _promptIndex = (_promptIndex + 1) % _interrogationPrompts.length;
      } else {
        _spotlightPlayer = player;
      }
    });
  }

  void _nextQuestion() {
    AppFeedbackScope.maybeRead(context)?.playSelect();
    setState(() {
      _promptIndex = (_promptIndex + 1) % _interrogationPrompts.length;
    });
  }

  void _toggleSuspectFlag(String playerId) {
    AppFeedbackScope.maybeRead(context)?.playSelect();
    setState(() {
      if (!_suspectedIds.add(playerId)) {
        _suspectedIds.remove(playerId);
      }
    });
  }

  List<String> _notesForPlayer(String playerId) => [
    for (final turn in widget.clueTurns)
      if (turn.player.id == playerId &&
          turn.note != null &&
          turn.note!.isNotEmpty)
        turn.note!,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spotlight = _spotlightPlayer;
    final spotlightNotes = spotlight == null
        ? const <String>[]
        : _notesForPlayer(spotlight.id);
    final isSpotlightSus =
        spotlight != null && _suspectedIds.contains(spotlight.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Crimson-lit interrogation room header banner.
        ArcadeSurface(
          accentColor: AppColors.coral,
          borderWidth: 1.9,
          glowAlpha: 0.24,
          radius: AppRadius.card + 4,
          gradientColors: NoirPalette.crimsonCard,
          padding: EdgeInsets.zero,
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: NoirDossierBackdropPainter(
                      accentColor: AppColors.coral,
                      secondaryColor: AppColors.warmAmber,
                      beamAlpha: 0.20,
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const NoirHazardStripe(color: AppColors.coral, height: 6),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md + 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.fluorescent_rounded,
                                    size: 14,
                                    color: AppColors.coral,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'THE CLUES ARE IN.',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: AppColors.coral,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.9,
                                    ),
                                  ),
                                ],
                              ),
                              StickerStamp(
                                label: _suspectedIds.isEmpty
                                    ? 'INTERROGATION'
                                    : '${_suspectedIds.length} FLAGGED SUS',
                                backgroundColor: _suspectedIds.isEmpty
                                    ? AppColors.warmAmber
                                    : AppColors.coral,
                                outlined: _suspectedIds.isEmpty,
                                fontSize: 8.8,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Someone here is acting suspicious...',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Category: ${widget.category}. Debate out loud, press anyone '
                          'who sounded vague, then lock in your private votes.',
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
        const SizedBox(height: AppSpacing.md),

        // Shared responsive visual countdown timer card.
        CountdownTimerCard(
          key: const Key('discussion-timer-card'),
          durationSeconds: widget.durationSeconds,
          valueKey: const Key('discussion-timer-value'),
          toggleKey: const Key('discussion-timer-toggle'),
          resetKey: const Key('discussion-timer-reset'),
          onFinished: () {
            if (mounted) {
              setState(() => _timerExpired = true);
            }
          },
        ),
        AnimatedSize(
          duration: AppMotion.effectiveDuration(context, AppMotion.fast),
          curve: AppMotion.standardCurve,
          child: _timerExpired
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm + 2),
                  child: Container(
                    key: const Key('discussion-times-up-banner'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + 3,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF541428), Color(0xFF2D0D1E)],
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.button),
                      border: Border.all(color: AppColors.coral, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.coral.withValues(alpha: 0.28),
                          blurRadius: 14,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.campaign_rounded,
                          size: 18,
                          color: AppColors.coral,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            "Time's up — tap Ready to vote when you've picked a suspect!",
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: AppSpacing.md),

        // Optional tap-to-interrogate verbal desk.
        ArcadeSurface(
          accentColor: spotlight != null
              ? AppColors.coral
              : AppColors.outlineBright,
          borderWidth: spotlight != null ? 1.5 : 1.2,
          glowAlpha: spotlight != null ? 0.16 : 0.08,
          leftRailColor: AppColors.coral,
          gradientColors: NoirPalette.slateCard,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const NoirSectionTag(
                icon: Icons.record_voice_over_rounded,
                label: 'PUT SOMEONE ON THE SPOT (OPTIONAL)',
                color: AppColors.warmCream,
              ),
              const SizedBox(height: 3),
              Text(
                'Tap any player to pull up a verbal question or mark table heat.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.subtleCream,
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: AppSpacing.sm + 4),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final player in widget.players)
                    _SuspectDeskChip(
                      player: player,
                      isSpotlight: spotlight?.id == player.id,
                      isFlaggedSus: _suspectedIds.contains(player.id),
                      onTap: () => _grillPlayer(player),
                    ),
                ],
              ),
              AnimatedSize(
                duration: AppMotion.effectiveDuration(context, AppMotion.fast),
                curve: AppMotion.standardCurve,
                child: spotlight != null
                    ? Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.md),
                        child: Container(
                          key: const Key('interrogation-prompt-box'),
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF331123), Color(0xFF130C20)],
                            ),
                            borderRadius: BorderRadius.circular(
                              AppRadius.button + 2,
                            ),
                            border: Border.all(
                              color: AppColors.coral.withValues(alpha: 0.72),
                              width: 1.4,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              AppRadius.button + 0.5,
                            ),
                            child: Stack(
                              children: [
                                const Positioned.fill(
                                  child: IgnorePointer(
                                    child: CustomPaint(
                                      painter: NoirDossierBackdropPainter(
                                        accentColor: AppColors.coral,
                                        beamAlpha: 0.14,
                                        showGrid: false,
                                        showBrackets: true,
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          PlayerAvatar(
                                            nickname: spotlight.nickname,
                                            avatarIndex: spotlight.avatarIndex,
                                            size: 32,
                                            highlighted: true,
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          Expanded(
                                            child: Text(
                                              'HOT SEAT · ${spotlight.nickname.toUpperCase()}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: AppColors.coral,
                                                    fontSize: 9.6,
                                                    fontWeight: FontWeight.w900,
                                                    letterSpacing: 0.85,
                                                  ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6.5,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.obsidian
                                                  .withValues(alpha: 0.78),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadius.pill,
                                                  ),
                                              border: Border.all(
                                                color: AppColors.outlineBright,
                                              ),
                                            ),
                                            child: Text(
                                              'Q${_promptIndex + 1}/${_interrogationPrompts.length}',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: AppColors.mutedCream,
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w800,
                                                    fontFeatures: const [
                                                      FontFeature.tabularFigures(),
                                                    ],
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (spotlightNotes.isNotEmpty) ...[
                                        const SizedBox(height: AppSpacing.sm),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.sm + 2,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.obsidian
                                                .withValues(alpha: 0.68),
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.sm,
                                            ),
                                            border: Border.all(
                                              color: AppColors.arcadeMint
                                                  .withValues(alpha: 0.36),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.push_pin_rounded,
                                                size: 12,
                                                color: AppColors.arcadeMint,
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  'Logged clue: ${spotlightNotes.join(' · ')}',
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: theme
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: AppColors
                                                            .arcadeMint,
                                                        fontSize: 11.2,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: AppSpacing.sm + 2),
                                      Text(
                                        'Ask ${spotlight.nickname}: '
                                        '"${_interrogationPrompts[_promptIndex]}"',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              color: AppColors.white,
                                              fontWeight: FontWeight.w700,
                                              height: 1.38,
                                            ),
                                      ),
                                      const SizedBox(height: AppSpacing.md - 2),
                                      Wrap(
                                        spacing: AppSpacing.sm,
                                        runSpacing: AppSpacing.sm,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          OutlinedButton.icon(
                                            key: const Key(
                                              'next-interrogation-question',
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  AppColors.warmCream,
                                              backgroundColor: AppColors
                                                  .obsidian
                                                  .withValues(alpha: 0.55),
                                              side: BorderSide(
                                                color: AppColors.outlineBright
                                                    .withValues(alpha: 0.85),
                                              ),
                                              minimumSize: const Size(0, 40),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal:
                                                        AppSpacing.sm + 5,
                                                  ),
                                            ),
                                            onPressed: _nextQuestion,
                                            icon: const Icon(
                                              Icons.refresh_rounded,
                                              size: 16,
                                            ),
                                            label: const Text('Next question'),
                                          ),
                                          Material(
                                            color: Colors.transparent,
                                            child: InkWell(
                                              key: Key(
                                                'flag-suspect-${spotlight.id}',
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadius.pill,
                                                  ),
                                              onTap: () => _toggleSuspectFlag(
                                                spotlight.id,
                                              ),
                                              child: AnimatedContainer(
                                                duration:
                                                    AppMotion.effectiveDuration(
                                                      context,
                                                      AppMotion.fast,
                                                    ),
                                                height: 40,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal:
                                                          AppSpacing.sm + 6,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: isSpotlightSus
                                                      ? AppColors.coral
                                                      : AppColors.coral
                                                            .withValues(
                                                              alpha: 0.12,
                                                            ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        AppRadius.pill,
                                                      ),
                                                  border: Border.all(
                                                    color: AppColors.coral
                                                        .withValues(
                                                          alpha: isSpotlightSus
                                                              ? 1.0
                                                              : 0.65,
                                                        ),
                                                    width: 1.4,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      isSpotlightSus
                                                          ? Icons
                                                                .visibility_rounded
                                                          : Icons
                                                                .visibility_outlined,
                                                      size: 15,
                                                      color: isSpotlightSus
                                                          ? AppColors.obsidian
                                                          : AppColors.coral,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      isSpotlightSus
                                                          ? 'Flagged sus'
                                                          : 'Mark sus',
                                                      style: theme
                                                          .textTheme
                                                          .labelMedium
                                                          ?.copyWith(
                                                            color:
                                                                isSpotlightSus
                                                                ? AppColors
                                                                      .obsidian
                                                                : AppColors
                                                                      .warmCream,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ),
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
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),

        if (widget.clueTurns.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ClueHistoryCard(turns: widget.clueTurns),
        ],

        const SizedBox(height: AppSpacing.sm + 2),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.mutedCream,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 4,
                vertical: AppSpacing.xs + 2,
              ),
              backgroundColor: AppColors.obsidian.withValues(alpha: 0.55),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                side: BorderSide(
                  color: AppColors.outlineDark.withValues(alpha: 0.85),
                ),
              ),
              textStyle: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 11.2,
              ),
            ),
            onPressed: widget.onSkipWord,
            icon: const Icon(Icons.skip_next_rounded, size: 15),
            label: const Text('Skip word & redeal'),
          ),
        ),
      ],
    );
  }
}

class _SuspectDeskChip extends StatelessWidget {
  const _SuspectDeskChip({
    required this.player,
    required this.isSpotlight,
    required this.isFlaggedSus,
    required this.onTap,
  });

  final Player player;
  final bool isSpotlight;
  final bool isFlaggedSus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('interrogate-${player.id}'),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.effectiveDuration(context, AppMotion.fast),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 2,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            color: isSpotlight
                ? AppColors.coral.withValues(alpha: 0.26)
                : isFlaggedSus
                ? AppColors.coral.withValues(alpha: 0.13)
                : AppColors.obsidian.withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: isSpotlight
                  ? AppColors.coral
                  : isFlaggedSus
                  ? AppColors.coral.withValues(alpha: 0.72)
                  : AppColors.outlineDark.withValues(alpha: 0.85),
              width: isSpotlight ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlayerAvatar(
                nickname: player.nickname,
                avatarIndex: player.avatarIndex,
                size: 22,
                highlighted: isSpotlight,
              ),
              const SizedBox(width: 6),
              Text(
                player.nickname,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: isSpotlight ? AppColors.white : AppColors.warmCream,
                ),
              ),
              if (isFlaggedSus) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.coral.withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: AppColors.coral.withValues(alpha: 0.75),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('👀', style: TextStyle(fontSize: 10)),
                      const SizedBox(width: 2.5),
                      Text(
                        'SUS',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: const Color(0xFFFFD4CB),
                          fontSize: 8.2,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
