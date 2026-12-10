import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../core/widgets/tactile_press.dart';
import '../../../../domain/models/whos_that_models.dart';
import '../../shared/countdown_timer_card.dart';
import 'studio_show_stage.dart';
import 'voting_reveal_view.dart';

/// Optional 15-second "on the stand" talk-show hot seat mini-event for the
/// player(s) picked by the room.
///
/// Purely a lightweight visual timer & spoken-alibi spark for an in-person
/// moment — never accesses the microphone, camera, or recording.
class PlayerDefenseView extends StatefulWidget {
  const PlayerDefenseView({
    super.key,
    required this.result,
    required this.onSelectReaction,
    this.onSelectVerdict,
    this.durationSeconds = 15,
  });

  final WhosThatRoundResult result;
  final ValueChanged<WhosThatReaction> onSelectReaction;
  final ValueChanged<WhosThatDefenseVerdict>? onSelectVerdict;
  final int durationSeconds;

  @override
  State<PlayerDefenseView> createState() => _PlayerDefenseViewState();
}

class _PlayerDefenseViewState extends State<PlayerDefenseView> {
  static const List<String> _alibiSparks = [
    'Deny everything',
    'Blame the group chat',
    'Plot twist: own it',
  ];

  bool _timerExpired = false;

  @override
  void didUpdateWidget(covariant PlayerDefenseView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result.roundNumber != widget.result.roundNumber) {
      _timerExpired = false;
    }
  }

  String _verdictCaption(WhosThatDefenseVerdict verdict) => switch (verdict) {
    WhosThatDefenseVerdict.forgiven => 'Case dismissed — smooth save.',
    WhosThatDefenseVerdict.guilty => 'No alibi survived that room.',
    WhosThatDefenseVerdict.ownedIt => 'Zero regrets, total respect.',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final motion = AppMotion.effectiveDuration(context, AppMotion.fast);
    final result = widget.result;
    final names = result.winners.map((p) => p.nickname).join(' & ');
    final verdict = result.defenseVerdict;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Dramatic overhead crimson-amber hot-seat spotlight stage.
        ArcadeSurface(
          accentColor: AppColors.coral,
          borderWidth: 2.2,
          glowAlpha: 0.36,
          radius: AppRadius.card + 8,
          padding: EdgeInsets.zero,
          gradientColors: const [
            Color(0xFF56183A),
            Color(0xFF2B103E),
            Color(0xFF130824),
          ],
          child: CustomPaint(
            painter: const StudioSpotlightsPainter(
              leftBeamColor: AppColors.coral,
              rightBeamColor: studioGoldBright,
              centerOverheadOnly: true,
              beamAlpha: 0.34,
              showCornerBrackets: true,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md + 4,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                children: [
                  Container(
                    width: 52,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.coral,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.coral.withValues(alpha: 0.9),
                          blurRadius: 14,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.xs + 2,
                    runSpacing: AppSpacing.xs,
                    children: [
                      const StickerStamp(
                        label: 'DEFEND YOURSELF',
                        backgroundColor: AppColors.coral,
                        icon: Icons.record_voice_over_rounded,
                        fontSize: 10,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.obsidian.withValues(alpha: 0.68),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: studioGoldBright.withValues(alpha: 0.62),
                          ),
                        ),
                        child: Text(
                          'HOT SEAT',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: studioGoldBright,
                            fontSize: 9.4,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md + 4),
                  StudioSpotlightPedestal(
                    glowColor: AppColors.coral,
                    width: result.winners.length > 1 ? 196 : 144,
                    child: Wrap(
                      spacing: AppSpacing.sm + 2,
                      runSpacing: AppSpacing.sm,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final winner in result.winners)
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.coral,
                                    width: 2.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.coral.withValues(
                                        alpha: 0.56,
                                      ),
                                      blurRadius: 22,
                                    ),
                                  ],
                                ),
                                child: PlayerAvatar(
                                  nickname: winner.nickname,
                                  avatarIndex: winner.avatarIndex,
                                  size: result.winners.length == 1 ? 74 : 58,
                                  highlighted: true,
                                ),
                              ),
                              if (result.winners.length == 1)
                                Positioned(
                                  right: -4,
                                  bottom: -2,
                                  child: Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: studioGoldBright,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.obsidian,
                                        width: 1.8,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.mic_rounded,
                                      size: 14,
                                      color: AppColors.obsidian,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  Text(
                    '$names, care to explain yourself?',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: AppColors.white,
                      fontSize: 23.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.obsidian.withValues(alpha: 0.56),
                      borderRadius: BorderRadius.circular(AppRadius.button + 2),
                      border: Border.all(
                        color: AppColors.coral.withValues(alpha: 0.40),
                      ),
                    ),
                    child: Text(
                      result.prompt.text,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.warmCream.withValues(alpha: 0.90),
                        height: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final tip in _alibiSparks)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: studioGoldBright.withValues(alpha: 0.26),
                            ),
                          ),
                          child: Text(
                            tip,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: studioGoldBright.withValues(alpha: 0.88),
                              fontSize: 10.6,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md - 2),
        CountdownTimerCard(
          key: const Key('defense-timer-card'),
          durationSeconds: widget.durationSeconds,
          valueKey: const Key('defense-timer-value'),
          toggleKey: const Key('defense-timer-toggle'),
          resetKey: const Key('defense-timer-reset'),
          onFinished: () {
            if (mounted) {
              setState(() => _timerExpired = true);
            }
          },
        ),
        AnimatedSize(
          duration: motion,
          curve: AppMotion.standardCurve,
          child: _timerExpired
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm + 2),
                  child: Container(
                    key: const Key('defense-times-up-banner'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.coral.withValues(alpha: 0.34),
                          AppColors.flaskMagenta.withValues(alpha: 0.24),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.button + 3),
                      border: Border.all(color: AppColors.coral, width: 1.7),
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
                          Icons.notifications_active_rounded,
                          size: 18,
                          color: AppColors.lime,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "BUZZER — time's up! Drop the jury verdict below.",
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
        if (widget.onSelectVerdict != null) ...[
          const SizedBox(height: AppSpacing.md - 2),
          ArcadeSurface(
            accentColor: verdict != null
                ? whosThatVerdictAccent(verdict)
                : studioGoldMid,
            borderWidth: verdict != null ? 1.7 : 1.2,
            showBottomLedge: false,
            gradientColors: const [Color(0xE626144D), Color(0xF013092A)],
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.gavel_rounded,
                      size: 14,
                      color: verdict != null
                          ? whosThatVerdictAccent(verdict)
                          : AppColors.lime,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        verdict == null
                            ? 'JURY VERDICT (OPTIONAL)'
                            : 'JURY VERDICT: ${verdict.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: verdict != null
                              ? whosThatVerdictAccent(verdict)
                              : AppColors.lime,
                          fontSize: 10,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                Row(
                  children: [
                    for (final (i, option)
                        in WhosThatDefenseVerdict.values.indexed) ...[
                      if (i > 0) const SizedBox(width: AppSpacing.xs + 3),
                      Expanded(
                        child: _JuryVerdictStampButton(
                          key: Key('defense-verdict-${option.id}'),
                          verdict: option,
                          selected: verdict == option,
                          dimmed: verdict != null && verdict != option,
                          onTap: () {
                            AppFeedbackScope.maybeRead(context)?.playReveal();
                            widget.onSelectVerdict!(option);
                          },
                        ),
                      ),
                    ],
                  ],
                ),
                if (verdict != null) ...[
                  const SizedBox(height: AppSpacing.sm + 2),
                  Text(
                    _verdictCaption(verdict),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.warmCream,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md - 2),
        WhosThatReactionStrip(
          selectedReaction: result.reaction,
          onSelectReaction: widget.onSelectReaction,
        ),
      ],
    );
  }
}

class _JuryVerdictStampButton extends StatelessWidget {
  const _JuryVerdictStampButton({
    super.key,
    required this.verdict,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  final WhosThatDefenseVerdict verdict;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = whosThatVerdictAccent(verdict);
    final icon = whosThatVerdictIcon(verdict);
    final motion = AppMotion.effectiveDuration(context, AppMotion.fast);

    return Semantics(
      button: true,
      selected: selected,
      label: verdict.label,
      child: AnimatedOpacity(
        duration: motion,
        opacity: dimmed ? 0.42 : 1.0,
        child: TactilePress(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadius.button + 3),
              child: AnimatedContainer(
                duration: motion,
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.button + 3),
                  gradient: selected
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            accent.withValues(alpha: 0.40),
                            accent.withValues(alpha: 0.18),
                          ],
                        )
                      : null,
                  color: selected ? null : const Color(0xCC110824),
                  border: Border.all(
                    color: selected ? accent : accent.withValues(alpha: 0.36),
                    width: selected ? 2.0 : 1.1,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.38),
                            blurRadius: 14,
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? accent
                            : accent.withValues(alpha: 0.16),
                      ),
                      child: Icon(
                        icon,
                        size: 18,
                        color: selected ? AppColors.obsidian : accent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      verdict.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: selected ? AppColors.white : AppColors.warmCream,
                        fontSize: 9.8,
                        letterSpacing: 0.5,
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
