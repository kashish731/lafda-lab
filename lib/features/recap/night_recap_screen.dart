import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_config.dart';
import '../../app/app_feedback_scope.dart';
import '../../app/night_recap_controller.dart';
import '../../app/night_recap_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/ambient_backdrop.dart';
import '../../core/widgets/app_state_views.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/game_card.dart';
import '../../core/widgets/game_emblem.dart';
import '../../core/widgets/tactile_press.dart';
import '../../data/local/game_catalog.dart';
import '../../domain/models/night_recap.dart';

/// Cross-game local Night Recap summarising completed sessions from *Who's
/// That?*, *Dare Roulette*, and *The Impostor*.
///
/// Stored strictly on-device; copying/sharing is always an explicit user tap.
class NightRecapScreen extends StatelessWidget {
  const NightRecapScreen({super.key});

  Future<void> _confirmClear(
    BuildContext context,
    NightRecapController recap,
  ) async {
    AppFeedbackScope.maybeRead(context)?.playButtonTap();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Night Recap?'),
        content: const Text(
          'This removes saved game highlights from this phone. '
          'Your current party roster stays untouched.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep recap'),
          ),
          FilledButton(
            key: const Key('confirm-clear-recap-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await recap.clearAll();
    }
  }

  void _copySummary(BuildContext context, NightRecapController recap) {
    final text = recap.buildShareableSummary();
    Clipboard.setData(ClipboardData(text: text));
    AppFeedbackScope.maybeRead(context)?.playSelect();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Night recap copied to clipboard!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recap = NightRecapScope.of(context);
    final entries = recap.entries;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AmbientBackdrop(
      accentColor: AppColors.lime,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Night Recap'),
          actions: [
            if (!recap.isEmpty)
              IconButton(
                key: const Key('clear-recap-icon-button'),
                tooltip: 'Clear Night Recap',
                onPressed: () => _confirmClear(context, recap),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
          ],
        ),
        body: ContentWidth(
          child: recap.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.screen),
                    child: AppEmptyState(
                      icon: Icons.auto_awesome_rounded,
                      title: 'No memories logged yet',
                      message:
                          'Finish a round of Who\'s That?, Dare Roulette, or '
                          'The Impostor and your night\'s best moments will '
                          'appear right here — saved locally on this phone.',
                      actionLabel: 'Start a party',
                      onAction: () {
                        AppFeedbackScope.maybeRead(context)?.playButtonTap();
                        context.push(AppRoutes.partySetup);
                      },
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.sm,
                    AppSpacing.screen,
                    AppSpacing.xl,
                  ),
                  children: [
                    // Night overview hero card.
                    Container(
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        border: Border.all(
                          color: AppColors.lime.withValues(alpha: 0.72),
                          width: 1.6,
                        ),
                      ),
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${AppConfig.appName} · TONIGHT\'S RECAP',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.lime,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${recap.totalGamesPlayed} '
                            '${recap.totalGamesPlayed == 1 ? 'game' : 'games'} · '
                            '${recap.totalRoundsPlayed} '
                            '${recap.totalRoundsPlayed == 1 ? 'round' : 'rounds'}',
                            key: const Key('night-recap-totals'),
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            AppConfig.tagline,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              for (final game in gameCatalog)
                                if (recap.countForGame(game.id) > 0)
                                  _MiniCountPill(
                                    label:
                                        '${game.title}: ${recap.countForGame(game.id)}',
                                    color: game.id.accent,
                                  ),
                            ],
                          ),
                          if (recap.distinctPlayers.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Crew: ${recap.distinctPlayers.join(', ')}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'HIGHLIGHTS',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (final entry in entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _RecapEntryCard(entry: entry),
                      ),
                  ],
                ),
        ),
        bottomNavigationBar: recap.isEmpty
            ? null
            : SafeArea(
                child: ContentWidth(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.sm,
                      AppSpacing.screen,
                      AppSpacing.md,
                    ),
                    child: TactilePress(
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const Key('copy-night-recap-button'),
                          onPressed: () => _copySummary(context, recap),
                          icon: const Icon(Icons.copy_rounded),
                          label: const Text('COPY NIGHT RECAP'),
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

class _MiniCountPill extends StatelessWidget {
  const _MiniCountPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: AppColors.warmCream, fontSize: 11),
      ),
    );
  }
}

class _RecapEntryCard extends StatelessWidget {
  const _RecapEntryCard({required this.entry});

  final GameRecapEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final game = gameById(entry.gameId);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GameEmblem(gameId: entry.gameId, size: 42),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${game.title.toUpperCase()} · '
                        '${entry.isCompanionMode ? 'WI-FI' : 'PASS THE PHONE'}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: entry.gameId.accent,
                          fontSize: 10,
                        ),
                      ),
                      Text(entry.headline, style: theme.textTheme.titleMedium),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              entry.highlight,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (entry.awardTitle != null &&
                entry.awardRecipients.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.electricPurple.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  '🏆 ${entry.awardTitle}: ${entry.awardRecipients.join(', ')}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.warmCream,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
