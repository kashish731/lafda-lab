import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/arcade_button.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../domain/models/impostor_models.dart';
import '../../../../domain/models/player.dart';
import 'noir_dossier_widgets.dart';

/// Interactive detective evidence board for the turn-by-turn clue phase.
///
/// Tracks the active speaker clockwise from the randomised starting speaker,
/// supports optional short spoken-clue notes, and displays clue progress and
/// pinned evidence cards without ever revealing roles or the secret word.
class ClueRoundView extends StatefulWidget {
  const ClueRoundView({
    super.key,
    required this.category,
    required this.startingSpeaker,
    required this.speakerOrder,
    required this.currentSpeaker,
    required this.currentLap,
    required this.recommendedLaps,
    required this.totalTurns,
    required this.completedTurns,
    required this.spokenInCurrentLap,
    required this.onClueGiven,
    required this.onSkipToDiscussion,
    required this.onSkipWord,
  });

  final String category;
  final Player startingSpeaker;
  final List<Player> speakerOrder;
  final Player? currentSpeaker;
  final int currentLap;
  final int recommendedLaps;
  final int totalTurns;
  final List<ImpostorClueTurn> completedTurns;
  final Set<String> spokenInCurrentLap;
  final ValueChanged<String?> onClueGiven;
  final VoidCallback onSkipToDiscussion;
  final VoidCallback onSkipWord;

  @override
  State<ClueRoundView> createState() => _ClueRoundViewState();
}

class _ClueRoundViewState extends State<ClueRoundView> {
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _handleClueGiven() {
    final note = _noteController.text.trim();
    _noteController.clear();
    AppFeedbackScope.maybeRead(context)?.playSelect();
    widget.onClueGiven(note.isEmpty ? null : note);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final speaker = widget.currentSpeaker;
    final doneCount = widget.completedTurns.length;
    final lapCopy = widget.recommendedLaps == 2
        ? '2 quick rounds of short clues around the room (tuned for 3–4 players).'
        : '1 round of short clues clockwise — no saying the secret word.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Evidence board header & segmented turn progress rail.
        ArcadeSurface(
          accentColor: AppColors.arcadeMint,
          borderWidth: 1.5,
          glowAlpha: 0.16,
          gradientColors: NoirPalette.slateCard,
          leftRailColor: AppColors.lime,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.folder_open_rounded,
                          size: 14,
                          color: AppColors.lime,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'CLUE & DISCUSSION',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.lime,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.85,
                            fontSize: 10.2,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.obsidian.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: AppColors.lime.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        'Lap ${widget.currentLap} of ${widget.recommendedLaps} · '
                        '$doneCount/${widget.totalTurns}',
                        key: const Key('clue-progress-label'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.warmCream,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Category: ${widget.category}',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                lapCopy,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.mutedCream,
                ),
              ),
              const SizedBox(height: AppSpacing.sm + 4),
              Row(
                children: [
                  for (var i = 0; i < widget.totalTurns; i++) ...[
                    Expanded(
                      child: AnimatedContainer(
                        duration: AppMotion.effectiveDuration(
                          context,
                          AppMotion.fast,
                        ),
                        height: 6.5,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          color: i < doneCount
                              ? AppColors.lime
                              : i == doneCount
                              ? AppColors.electricPurple
                              : AppColors.obsidian.withValues(alpha: 0.82),
                          border: Border.all(
                            color: i < doneCount
                                ? AppColors.lime
                                : i == doneCount
                                ? AppColors.arcadeMint.withValues(alpha: 0.85)
                                : AppColors.outlineDark,
                            width: 0.8,
                          ),
                        ),
                      ),
                    ),
                    if (i + 1 < widget.totalTurns) const SizedBox(width: 4),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Active speaker spotlight desk.
        if (speaker != null)
          AnimatedSwitcher(
            duration: AppMotion.effectiveDuration(context, AppMotion.standard),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0.03, 0),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: AppMotion.standardCurve,
                      ),
                    ),
                child: child,
              ),
            ),
            child: ArcadeSurface(
              key: ValueKey('speaker-${speaker.id}-$doneCount'),
              accentColor: AppColors.electricPurple,
              borderWidth: 2.0,
              glowAlpha: 0.28,
              radius: AppRadius.card + 4,
              gradientColors: NoirPalette.violetDesk,
              padding: EdgeInsets.zero,
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: NoirDossierBackdropPainter(
                          accentColor: AppColors.electricPurple,
                          secondaryColor: AppColors.arcadeMint,
                          beamAlpha: 0.19,
                        ),
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const NoirHazardStripe(
                        color: AppColors.electricPurple,
                        height: 6,
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.md + 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.arcadeMint.withValues(
                                        alpha: 0.8,
                                      ),
                                      width: 1.6,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.electricPurple
                                            .withValues(alpha: 0.45),
                                        blurRadius: 16,
                                      ),
                                    ],
                                  ),
                                  child: PlayerAvatar(
                                    nickname: speaker.nickname,
                                    avatarIndex: speaker.avatarIndex,
                                    size: 50,
                                    highlighted: true,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 2,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.record_voice_over_rounded,
                                                size: 12,
                                                color: AppColors.arcadeMint,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'SPEAKING NOW',
                                                style: theme
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color:
                                                          AppColors.arcadeMint,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      letterSpacing: 0.85,
                                                      fontSize: 9.8,
                                                    ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '· TURN ${doneCount + 1}/${widget.totalTurns}',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: AppColors.subtleCream,
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w700,
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        speaker.nickname,
                                        key: const Key('active-speaker-name'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.headlineSmall
                                            ?.copyWith(
                                              color: AppColors.white,
                                              fontWeight: FontWeight.w900,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Say one short clue out loud without naming the word.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: AppColors.mutedCream,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextField(
                              key: const Key('clue-note-input'),
                              controller: _noteController,
                              maxLength: 60,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _handleClueGiven(),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.white,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Optional clue note',
                                hintText: 'e.g. "Late night", "Crispy"...',
                                counterText: '',
                                isDense: true,
                                filled: true,
                                fillColor: AppColors.obsidian.withValues(
                                  alpha: 0.78,
                                ),
                                prefixIcon: const Icon(
                                  Icons.edit_note_rounded,
                                  size: 20,
                                  color: AppColors.arcadeMint,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: 13,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.button,
                                  ),
                                  borderSide: BorderSide(
                                    color: AppColors.outlineBright.withValues(
                                      alpha: 0.72,
                                    ),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.button,
                                  ),
                                  borderSide: const BorderSide(
                                    color: AppColors.arcadeMint,
                                    width: 1.7,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm + 4),
                            ArcadeButton(
                              buttonKey: const Key('clue-given-button'),
                              label: doneCount + 1 >= widget.totalTurns
                                  ? 'CLUE GIVEN · OPEN DISCUSSION'
                                  : 'CLUE GIVEN · NEXT SPEAKER',
                              icon: Icons.check_rounded,
                              tone: ArcadeTone.purple,
                              height: 50,
                              onPressed: _handleClueGiven,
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

        // Numbered speaking order board.
        ArcadeSurface(
          accentColor: AppColors.outlineBright,
          borderWidth: 1.2,
          glowAlpha: 0.08,
          gradientColors: NoirPalette.slateCard,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NoirSectionTag(
                icon: Icons.format_list_numbered_rounded,
                label:
                    'SPEAKING ORDER (STARTS WITH ${widget.startingSpeaker.nickname.toUpperCase()})',
                color: AppColors.mutedCream,
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (var i = 0; i < widget.speakerOrder.length; i++)
                    _SpeakerOrderPill(
                      orderNumber: i + 1,
                      player: widget.speakerOrder[i],
                      isActive: speaker?.id == widget.speakerOrder[i].id,
                      hasSpoken: widget.spokenInCurrentLap.contains(
                        widget.speakerOrder[i].id,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        if (widget.completedTurns.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ClueHistoryCard(turns: widget.completedTurns),
        ],

        const SizedBox(height: AppSpacing.sm + 2),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              _QuietBoardAction(
                buttonKey: const Key('skip-to-discussion-button'),
                icon: Icons.forum_outlined,
                label: 'Open discussion',
                accent: AppColors.arcadeMint,
                onPressed: widget.onSkipToDiscussion,
              ),
              _QuietBoardAction(
                icon: Icons.skip_next_rounded,
                label: 'Skip word & redeal',
                accent: AppColors.mutedCream,
                onPressed: widget.onSkipWord,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SpeakerOrderPill extends StatelessWidget {
  const _SpeakerOrderPill({
    required this.orderNumber,
    required this.player,
    required this.isActive,
    required this.hasSpoken,
  });

  final int orderNumber;
  final Player player;
  final bool isActive;
  final bool hasSpoken;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = isActive
        ? AppColors.arcadeMint
        : hasSpoken
        ? AppColors.lime.withValues(alpha: 0.62)
        : AppColors.outlineDark.withValues(alpha: 0.85);

    return AnimatedContainer(
      duration: AppMotion.effectiveDuration(context, AppMotion.fast),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 1,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.electricPurple.withValues(alpha: 0.34)
            : hasSpoken
            ? AppColors.lime.withValues(alpha: 0.08)
            : AppColors.obsidian.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: borderColor, width: isActive ? 1.6 : 1.0),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: AppColors.electricPurple.withValues(alpha: 0.32),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 17,
            height: 17,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive
                  ? AppColors.arcadeMint
                  : hasSpoken
                  ? AppColors.lime.withValues(alpha: 0.22)
                  : AppColors.surfacePurpleBright.withValues(alpha: 0.7),
            ),
            child: Text(
              '$orderNumber',
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 9.2,
                fontWeight: FontWeight.w900,
                color: isActive
                    ? AppColors.obsidian
                    : hasSpoken
                    ? AppColors.lime
                    : AppColors.subtleCream,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 5),
          PlayerAvatar(
            nickname: player.nickname,
            avatarIndex: player.avatarIndex,
            size: 22,
            highlighted: isActive,
          ),
          const SizedBox(width: 6),
          Text(
            player.nickname,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
              color: isActive
                  ? AppColors.white
                  : hasSpoken
                  ? AppColors.warmCream
                  : AppColors.mutedCream,
            ),
          ),
          const SizedBox(width: 5),
          if (isActive)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 5.5,
                vertical: 1.5,
              ),
              decoration: BoxDecoration(
                color: AppColors.electricPurple,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: AppColors.arcadeMint.withValues(alpha: 0.8),
                  width: 0.8,
                ),
              ),
              child: Text(
                'LIVE',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 8.6,
                  fontWeight: FontWeight.w900,
                  color: AppColors.white,
                ),
              ),
            )
          else if (hasSpoken)
            const Icon(
              Icons.check_circle_rounded,
              size: 14,
              color: AppColors.lime,
            )
          else
            Icon(
              Icons.schedule_rounded,
              size: 13,
              color: AppColors.subtleCream.withValues(alpha: 0.7),
            ),
        ],
      ),
    );
  }
}

class _QuietBoardAction extends StatelessWidget {
  const _QuietBoardAction({
    this.buttonKey,
    required this.icon,
    required this.label,
    required this.accent,
    required this.onPressed,
  });

  final Key? buttonKey;
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      key: buttonKey,
      style: TextButton.styleFrom(
        foregroundColor: accent,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 4,
          vertical: AppSpacing.xs + 2,
        ),
        backgroundColor: AppColors.obsidian.withValues(alpha: 0.56),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          side: BorderSide(color: accent.withValues(alpha: 0.34)),
        ),
        textStyle: Theme.of(context).textTheme.labelSmall
            ?.copyWith(fontWeight: FontWeight.w700, fontSize: 11.2),
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 15),
      label: Text(label),
    );
  }
}

/// Pinned-evidence clue log shared across Clue Round, Discussion, and Recap.
///
/// Renders exact clue notes verbatim without storing or revealing role data.
class ClueHistoryCard extends StatelessWidget {
  const ClueHistoryCard({super.key, required this.turns});

  final List<ImpostorClueTurn> turns;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ArcadeSurface(
      key: const Key('clue-history-card'),
      accentColor: AppColors.arcadeMint,
      borderWidth: 1.3,
      glowAlpha: 0.10,
      leftRailColor: AppColors.arcadeMint,
      gradientColors: NoirPalette.slateCard,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NoirSectionTag(
            icon: Icons.push_pin_rounded,
            label: 'CLUE HISTORY',
            color: AppColors.arcadeMint,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.obsidian.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: AppColors.arcadeMint.withValues(alpha: 0.38),
                ),
              ),
              child: Text(
                '${turns.length} LOGGED',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.mutedCream,
                  fontSize: 8.8,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          for (var i = 0; i < turns.length; i++)
            _EvidenceEntryRow(turn: turns[i], isLast: i + 1 == turns.length),
        ],
      ),
    );
  }
}

class _EvidenceEntryRow extends StatelessWidget {
  const _EvidenceEntryRow({required this.turn, required this.isLast});

  final ImpostorClueTurn turn;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final code = turn.turnNumber.toString().padLeft(2, '0');
    final hasNote = turn.note != null;

    return Container(
      margin: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.xs + 3),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs + 4,
      ),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(AppRadius.button - 3),
        border: Border.all(
          color: hasNote
              ? AppColors.arcadeMint.withValues(alpha: 0.34)
              : AppColors.outlineDark.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PlayerAvatar(
            nickname: turn.player.nickname,
            avatarIndex: turn.player.avatarIndex,
            size: 28,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${turn.player.nickname} · Lap ${turn.lapNumber}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.warmCream,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warmAmber.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: AppColors.warmAmber.withValues(alpha: 0.42),
                        ),
                      ),
                      child: Text(
                        'EV-$code',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.warmAmber,
                          fontSize: 8.2,
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasNote)
                      Container(
                        width: 2.5,
                        height: 15,
                        margin: const EdgeInsets.only(right: 6, top: 2),
                        decoration: BoxDecoration(
                          color: AppColors.arcadeMint,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    Expanded(
                      child: Text(
                        turn.note ?? 'Spoken clue given',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: hasNote
                              ? AppColors.white
                              : AppColors.subtleCream,
                          fontWeight: hasNote
                              ? FontWeight.w600
                              : FontWeight.w400,
                          fontStyle: hasNote
                              ? FontStyle.normal
                              : FontStyle.italic,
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
    );
  }
}
