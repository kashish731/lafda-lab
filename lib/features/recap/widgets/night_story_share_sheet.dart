import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_config.dart';
import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/arcade_button.dart';
import '../../../core/widgets/game_card.dart';
import '../../../core/widgets/party_brand_mark.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/sticker_stamp.dart';
import '../../../domain/models/game_definition.dart';
import '../../../domain/models/night_recap.dart';
import '../story_card_exporter.dart';
import 'night_recap_analytics.dart';

/// Curated neon visual themes for the 9:16 portrait Instagram Story card.
enum NightStoryTheme {
  midnightClub(
    label: 'Midnight',
    accent: AppColors.lime,
    secondary: AppColors.flaskMagenta,
    gradient: [
      Color(0xFF1A0D38),
      Color(0xFF39146B),
      Color(0xFF5D1878),
      Color(0xFF0E091A),
    ],
  ),
  afterpartyCoral(
    label: 'Afterparty',
    accent: AppColors.coral,
    secondary: AppColors.warmAmber,
    gradient: [
      Color(0xFF2B0B1E),
      Color(0xFF5A142D),
      Color(0xFF7B2632),
      Color(0xFF100814),
    ],
  ),
  arcadeMint(
    label: 'Mint Lab',
    accent: AppColors.arcadeMint,
    secondary: AppColors.lime,
    gradient: [
      Color(0xFF0A1F29),
      Color(0xFF143547),
      Color(0xFF241B52),
      Color(0xFF0A0916),
    ],
  );

  const NightStoryTheme({
    required this.label,
    required this.accent,
    required this.secondary,
    required this.gradient,
  });

  final String label;
  final Color accent;
  final Color secondary;
  final List<Color> gradient;
}

/// Opens the branded 9:16 portrait Instagram Story share studio as a full-screen
/// modal dialog so the user can preview themes, enter borderless Clean View,
/// export a 1080 × 1920 PNG on explicit tap, or copy the spoiler-safe text.
Future<void> showNightStoryShareSheet(
  BuildContext context, {
  required List<GameRecapEntry> entries,
  required NightRecapAnalytics analytics,
}) {
  AppFeedbackScope.maybeRead(context)?.playReveal();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close Story share card',
    barrierColor: const Color(0xF707050E),
    transitionDuration: AppMotion.effectiveDuration(
      context,
      AppMotion.pageTransition,
    ),
    transitionBuilder: (context, animation, _, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.standardCurve,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
    pageBuilder: (dialogContext, _, _) =>
        _NightStoryShareStudio(entries: entries, analytics: analytics),
  );
}

class _NightStoryShareStudio extends StatefulWidget {
  const _NightStoryShareStudio({
    required this.entries,
    required this.analytics,
  });

  final List<GameRecapEntry> entries;
  final NightRecapAnalytics analytics;

  @override
  State<_NightStoryShareStudio> createState() => _NightStoryShareStudioState();
}

class _NightStoryShareStudioState extends State<_NightStoryShareStudio> {
  final GlobalKey _boundaryKey = GlobalKey();
  NightStoryTheme _selectedTheme = NightStoryTheme.midnightClub;
  bool _cleanView = false;
  bool _saving = false;
  String? _statusMessage;

  Future<void> _savePng() async {
    if (_saving) return;
    final feedback = AppFeedbackScope.maybeRead(context);
    setState(() {
      _saving = true;
      _statusMessage = null;
    });
    try {
      final bytes = await StoryCardExporter.capturePngBytes(_boundaryKey);
      if (bytes == null) {
        if (!mounted) return;
        setState(() {
          _statusMessage = 'Could not render image — try Clean View instead.';
        });
        return;
      }
      final savedPath = await StoryCardExporter.savePngToGallery(bytes);
      if (!mounted) return;
      if (savedPath != null) {
        feedback?.playGameComplete();
        setState(() {
          _statusMessage = 'Saved 1080×1920 Story PNG to $savedPath';
        });
      } else {
        feedback?.playSelect();
        setState(() {
          _statusMessage =
              'PNG rendered (${(bytes.length / 1024).round()} KB). Use Clean View to screenshot on this device.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Save unavailable — tap Clean View to screenshot.';
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _copyText() {
    final text = formatNightRecapText(widget.entries);
    Clipboard.setData(ClipboardData(text: text));
    AppFeedbackScope.maybeRead(context)?.playSelect();
    setState(() => _statusMessage = 'Spoiler-safe recap copied to clipboard!');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final storyPoster = RepaintBoundary(
      key: _boundaryKey,
      child: NightStoryCard(
        key: const Key('night-story-share-card'),
        entries: widget.entries,
        analytics: widget.analytics,
        palette: _selectedTheme,
      ),
    );

    if (_cleanView) {
      return Scaffold(
        backgroundColor: AppColors.obsidian,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            AppFeedbackScope.maybeRead(context)?.playSelect();
            setState(() => _cleanView = false);
          },
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: 9 / 16,
                          child: storyPoster,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Screenshot ready · tap anywhere to exit Clean View',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.subtleCream,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.sm,
            AppSpacing.screen,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Story Share Card',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: AppColors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '9:16 portrait · spoiler-free & ready to post',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.mutedCream,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.outlined(
                    key: const Key('close-story-card-button'),
                    tooltip: 'Close Story card',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.obsidian.withValues(
                        alpha: 0.7,
                      ),
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    onPressed: () {
                      AppFeedbackScope.maybeRead(context)?.playButtonTap();
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              // Poster theme switcher chips.
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                alignment: WrapAlignment.center,
                children: [
                  for (final option in NightStoryTheme.values)
                    _ThemeChip(
                      key: Key('story-theme-${option.name}'),
                      option: option,
                      selected: _selectedTheme == option,
                      onTap: () {
                        AppFeedbackScope.maybeRead(context)?.playSelect();
                        setState(() => _selectedTheme = option);
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + 4),
              // Live fitted 9:16 portrait Story preview.
              Expanded(
                child: Center(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.card + 6),
                      boxShadow: [
                        BoxShadow(
                          color: _selectedTheme.accent.withValues(alpha: 0.28),
                          blurRadius: 34,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.card + 6),
                      child: AspectRatio(
                        aspectRatio: 9 / 16,
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: SizedBox(
                            width: 360,
                            height: 640,
                            child: storyPoster,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  key: const Key('story-export-status'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md - 2,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lime.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: AppColors.lime.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Text(
                    _statusMessage!,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.lime,
                      fontWeight: FontWeight.w800,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm + 4),
              ArcadeButton(
                buttonKey: const Key('save-story-png-button'),
                label: _saving ? 'SAVING STORY PNG...' : 'SAVE 9:16 STORY PNG',
                icon: _saving
                    ? Icons.hourglass_top_rounded
                    : Icons.download_rounded,
                tone: ArcadeTone.lime,
                height: 52,
                onPressed: _saving ? null : _savePng,
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      key: const Key('story-clean-view-button'),
                      onPressed: () {
                        AppFeedbackScope.maybeRead(context)?.playSelect();
                        setState(() => _cleanView = true);
                      },
                      icon: const Icon(Icons.fullscreen_rounded, size: 18),
                      label: const Text('Clean view'),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      key: const Key('story-copy-text-button'),
                      onPressed: _copyText,
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copy text'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    super.key,
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final NightStoryTheme option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.effectiveDuration(context, AppMotion.fast),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? option.accent.withValues(alpha: 0.22)
                : AppColors.surfacePurple.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected
                  ? option.accent
                  : Colors.white.withValues(alpha: 0.16),
              width: selected ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [option.accent, option.secondary],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                option.label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: selected ? AppColors.white : AppColors.mutedCream,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Self-contained branded 9:16 portrait Instagram Story recap poster (`360×640`
/// logical canvas scaled cleanly up to `1080×1920` on PNG capture).
///
/// Strictly renders real recorded session outcomes through
/// [sanitizeStoryHeadline], [sanitizeRecapHighlight], and [isHiddenRoleAward]
/// so hidden roles, secret words, contextual hints, and private ballots are
/// never exposed.
class NightStoryCard extends StatelessWidget {
  const NightStoryCard({
    super.key,
    required this.entries,
    required this.analytics,
    this.palette = NightStoryTheme.midnightClub,
  });

  final List<GameRecapEntry> entries;
  final NightRecapAnalytics analytics;
  final NightStoryTheme palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = palette.accent;
    final secondary = palette.secondary;
    final topAwards = analytics.awards.take(3).toList(growable: false);
    final topMoments = entries
        .take(topAwards.isEmpty ? 4 : 3)
        .toList(growable: false);
    final visibleCrew = analytics.crew.take(6).toList(growable: false);
    final extraCrew = analytics.crew.length - visibleCrew.length;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.gradient,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: _StoryPosterBackdropPainter(
                accent: accent,
                secondary: secondary,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Brand masthead lockup.
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.obsidian.withValues(alpha: 0.55),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.78),
                          width: 1.5,
                        ),
                      ),
                      child: const MascotFlaskImage(size: 36),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppConfig.appName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                              fontSize: 15.5,
                            ),
                          ),
                          Text(
                            AppConfig.tagline,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.warmCream.withValues(
                                alpha: 0.82,
                              ),
                              fontSize: 7.9,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    StickerStamp(
                      label: 'NIGHT RECAP',
                      backgroundColor: accent,
                      fontSize: 8.2,
                      angle: 0.035,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Hero headline.
                Text(
                  "TONIGHT'S VERDICT",
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accent,
                    fontSize: 9.2,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  analytics.wrappedHeadline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.displayMedium?.copyWith(
                    color: AppColors.white,
                    fontSize: 26,
                    height: 1.06,
                  ),
                ),
                const SizedBox(height: 14),

                // Three-column neon scoreboard.
                Row(
                  children: [
                    Expanded(
                      child: _StoryStatBox(
                        value: analytics.totalGames.toString().padLeft(2, '0'),
                        label: analytics.totalGames == 1 ? 'GAME' : 'GAMES',
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StoryStatBox(
                        value: analytics.totalRounds.toString().padLeft(2, '0'),
                        label: analytics.totalRounds == 1 ? 'ROUND' : 'ROUNDS',
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StoryStatBox(
                        value: analytics.crew.length.toString().padLeft(2, '0'),
                        label: 'CREW',
                        color: secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Game-mix pills.
                Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  children: [
                    for (final slice in analytics.gameMix)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.obsidian.withValues(alpha: 0.68),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: slice.gameId.accent.withValues(alpha: 0.78),
                            width: 1.1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _storyGameIcon(slice.gameId),
                              size: 11,
                              color: slice.gameId.accent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${slice.title} ×${slice.sessions}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.warmCream,
                                fontSize: 9.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // Spoiler-safe round honours shelf.
                if (topAwards.isNotEmpty) ...[
                  Text(
                    'TOP HONOURS',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.warmAmber,
                      fontSize: 8.8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final award in topAwards)
                    Container(
                      margin: const EdgeInsets.only(bottom: 5),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.obsidian.withValues(alpha: 0.64),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: award.gameId.accent.withValues(alpha: 0.56),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.workspace_premium_rounded,
                            size: 16,
                            color: award.gameId.accent,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              award.title.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.white,
                                fontSize: 9.6,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 118),
                            child: Text(
                              award.revealsHiddenRole
                                  ? 'Role sealed'
                                  : award.recipients.join(', '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: award.revealsHiddenRole
                                    ? AppColors.subtleCream
                                    : accent,
                                fontSize: 9.4,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 9),
                ],

                // Spoiler-safe highlight moments.
                Text(
                  'HIGHLIGHTS',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.warmCream.withValues(alpha: 0.78),
                    fontSize: 8.8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                for (final entry in topMoments)
                  Container(
                    margin: const EdgeInsets.only(bottom: 5.5),
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                    decoration: BoxDecoration(
                      color: AppColors.obsidian.withValues(alpha: 0.56),
                      borderRadius: BorderRadius.circular(10),
                      border: Border(
                        left: BorderSide(
                          color: entry.gameId.accent,
                          width: 3.0,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sanitizeStoryHeadline(entry),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.white,
                            fontSize: 10.6,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          sanitizeRecapHighlight(entry),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.mutedCream,
                            fontSize: 9.1,
                          ),
                        ),
                      ],
                    ),
                  ),

                const Spacer(),

                // Crew avatars roll.
                if (visibleCrew.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.obsidian.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width:
                              20.0 + (math.min(visibleCrew.length, 4) - 1) * 13,
                          height: 20,
                          child: Stack(
                            children: [
                              for (
                                var i = 0;
                                i < math.min(visibleCrew.length, 4);
                                i++
                              )
                                Positioned(
                                  left: i * 13.0,
                                  child: PlayerAvatar(
                                    nickname: visibleCrew[i],
                                    avatarIndex: analytics.avatarIndexFor(
                                      visibleCrew[i],
                                    ),
                                    size: 20,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            extraCrew > 0
                                ? '${visibleCrew.join(' · ')} +$extraCrew'
                                : visibleCrew.join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.warmCream,
                              fontSize: 9.3,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                // Privacy-safe footer trust seal.
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      size: 10.5,
                      color: accent.withValues(alpha: 0.88),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'SPOILER-FREE · NO SECRET WORDS OR PRIVATE BALLOTS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.warmCream.withValues(alpha: 0.72),
                          fontSize: 7.4,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.65,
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

class _StoryStatBox extends StatelessWidget {
  const _StoryStatBox({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.44), width: 1.2),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: color,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              height: 1.05,
              fontFeatures: AppTextStyles.tabularFigures,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.mutedCream,
              fontSize: 8.1,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryPosterBackdropPainter extends CustomPainter {
  const _StoryPosterBackdropPainter({
    required this.accent,
    required this.secondary,
  });

  final Color accent;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    // Diagonal crossed club light cones.
    final leftBeam = Path()
      ..moveTo(-20, 0)
      ..lineTo(size.width * 0.62, 0)
      ..lineTo(size.width * 0.92, size.height * 0.72)
      ..lineTo(size.width * 0.16, size.height * 0.80)
      ..close();
    canvas.drawPath(
      leftBeam,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent.withValues(alpha: 0.16), Colors.transparent],
        ).createShader(Offset.zero & size),
    );

    final rightOrb = Offset(size.width * 0.88, size.height * 0.16);
    canvas.drawCircle(
      rightOrb,
      size.width * 0.42,
      Paint()
        ..shader =
            RadialGradient(
              colors: [secondary.withValues(alpha: 0.28), Colors.transparent],
            ).createShader(
              Rect.fromCircle(center: rightOrb, radius: size.width * 0.42),
            ),
    );

    final lowerOrb = Offset(size.width * 0.14, size.height * 0.82);
    canvas.drawCircle(
      lowerOrb,
      size.width * 0.44,
      Paint()
        ..shader =
            RadialGradient(
              colors: [accent.withValues(alpha: 0.18), Colors.transparent],
            ).createShader(
              Rect.fromCircle(center: lowerOrb, radius: size.width * 0.44),
            ),
    );

    // Delicate halftone corner dot texture.
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.065);
    for (double y = 16; y < size.height; y += 22) {
      for (double x = 16; x < size.width; x += 22) {
        canvas.drawCircle(Offset(x, y), 0.9, dotPaint);
      }
    }

    // Crisp hairline editorial border framing the 9:16 card.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(9, 9, size.width - 18, size.height - 18),
        const Radius.circular(18),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = accent.withValues(alpha: 0.36),
    );

    // Subtle sparkle diamonds.
    final sparkPaint = Paint()..color = accent.withValues(alpha: 0.65);
    const stars = [(0.84, 0.25, 4.5), (0.90, 0.48, 3.0), (0.11, 0.60, 3.5)];
    for (final (fx, fy, r) in stars) {
      final cx = size.width * fx;
      final cy = size.height * fy;
      canvas.drawPath(
        Path()
          ..moveTo(cx, cy - r)
          ..lineTo(cx + r * 0.62, cy)
          ..lineTo(cx, cy + r)
          ..lineTo(cx - r * 0.62, cy)
          ..close(),
        sparkPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StoryPosterBackdropPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.secondary != secondary;
}

IconData _storyGameIcon(GameId id) => switch (id) {
  GameId.whosThat => Icons.campaign_rounded,
  GameId.dareRoulette => Icons.local_fire_department_rounded,
  GameId.impostor => Icons.shield_rounded,
};
