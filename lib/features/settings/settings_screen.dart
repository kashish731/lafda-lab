import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_config.dart';
import '../../app/app_feedback_scope.dart';
import '../../app/night_recap_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/accent_icon_tile.dart';
import '../../core/widgets/arcade_surface.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/party_brand_mark.dart';
import '../../core/widgets/stage_backdrop.dart';
import '../../core/widgets/sticker_stamp.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final feedback = AppFeedbackScope.of(context);
    final recap = NightRecapScope.maybeOf(context);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return StageBackdrop(
      stage: StageTheme.hub,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Settings')),
        body: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.xs,
              AppSpacing.screen,
              AppSpacing.xl,
            ),
            children: [
              const _SectionLabel('Sound & feel'),
              ArcadeSurface(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      key: const Key('settings-sound-toggle'),
                      secondary: AnimatedSwitcher(
                        duration: AppMotion.effectiveDuration(
                          context,
                          AppMotion.fast,
                        ),
                        child: AccentIconTile(
                          key: ValueKey(feedback.soundEnabled),
                          icon: feedback.soundEnabled
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          color: feedback.soundEnabled
                              ? AppColors.coral
                              : AppColors.subtleCream,
                          size: 38,
                        ),
                      ),
                      value: feedback.soundEnabled,
                      onChanged: feedback.setSoundEnabled,
                      title: const Text('Sound effects'),
                      subtitle: const Text(
                        'Arcade bottle ticks, card flips, buzzers and fanfares.',
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      key: const Key('settings-haptics-toggle'),
                      secondary: AnimatedSwitcher(
                        duration: AppMotion.effectiveDuration(
                          context,
                          AppMotion.fast,
                        ),
                        child: AccentIconTile(
                          key: ValueKey(feedback.hapticsEnabled),
                          icon: feedback.hapticsEnabled
                              ? Icons.vibration_rounded
                              : Icons.do_not_disturb_on_outlined,
                          color: feedback.hapticsEnabled
                              ? AppColors.electricPurple
                              : AppColors.subtleCream,
                          size: 38,
                        ),
                      ),
                      value: feedback.hapticsEnabled,
                      onChanged: feedback.setHapticsEnabled,
                      title: const Text('Haptics'),
                      subtitle: const Text(
                        'Tactile pulse on spins, votes and reveals.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const _SectionLabel('Saved on this phone'),
              ArcadeSurface(
                accentColor: AppColors.lime,
                borderWidth: 1.3,
                padding: EdgeInsets.zero,
                child: ListTile(
                  key: const Key('settings-open-recap-tile'),
                  leading: const AccentIconTile(
                    icon: Icons.emoji_events_rounded,
                    color: AppColors.lime,
                    size: 38,
                  ),
                  title: const Text('Night Recap'),
                  subtitle: Text(
                    recap == null || recap.isEmpty
                        ? 'Saved preferences stay on-device. No games logged yet.'
                        : '${recap.totalGamesPlayed} '
                              '${recap.totalGamesPlayed == 1 ? 'game' : 'games'} '
                              'saved locally on this phone.',
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.lime,
                  ),
                  onTap: () {
                    feedback.playButtonTap();
                    context.push(AppRoutes.recap);
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const _SectionLabel('Accessibility'),
              ArcadeSurface(
                padding: EdgeInsets.zero,
                child: ListTile(
                  key: const Key('settings-reduced-motion-tile'),
                  leading: const AccentIconTile(
                    icon: Icons.motion_photos_paused_rounded,
                    color: AppColors.arcadeMint,
                    size: 38,
                  ),
                  title: const Text('Reduced motion'),
                  subtitle: Text(
                    reducedMotion
                        ? 'System setting is On — transitions and bursts are minimised.'
                        : 'Follows your device accessibility animation setting.',
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.obsidian.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: reducedMotion
                            ? AppColors.lime
                            : AppColors.outlineBright,
                      ),
                    ),
                    child: Text(
                      reducedMotion ? 'ON' : 'AUTO',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: reducedMotion
                            ? AppColors.lime
                            : AppColors.mutedCream,
                        fontSize: 9.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const _SectionLabel('Privacy'),
              ArcadeSurface(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    const _PrivacyPoint('No account or sign-up needed.'),
                    Divider(
                      height: 1,
                      color: scheme.outline.withValues(alpha: 0.45),
                    ),
                    const _PrivacyPoint(
                      'Nicknames only. No real names required.',
                    ),
                    Divider(
                      height: 1,
                      color: scheme.outline.withValues(alpha: 0.45),
                    ),
                    const _PrivacyPoint('No ads, analytics or tracking.'),
                    Divider(
                      height: 1,
                      color: scheme.outline.withValues(alpha: 0.45),
                    ),
                    const _PrivacyPoint(
                      'No camera, microphone, contacts or location access.',
                    ),
                    Divider(
                      height: 1,
                      color: scheme.outline.withValues(alpha: 0.45),
                    ),
                    const _PrivacyPoint(
                      'Nothing is uploaded or shared automatically.',
                    ),
                    Divider(
                      height: 1,
                      color: scheme.outline.withValues(alpha: 0.45),
                    ),
                    const _PrivacyPoint(
                      'Story cards omit secret words, hidden roles and ballots.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const _SectionLabel('About'),
              ArcadeSurface(
                accentColor: AppColors.flaskMagenta,
                borderWidth: 1.4,
                glowAlpha: 0.16,
                gradientColors: const [Color(0xFF33185E), Color(0xFF1A0F30)],
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    const MascotFlaskImage(size: 72, showGlow: true),
                    const SizedBox(height: AppSpacing.sm),
                    Text(AppConfig.appName, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      AppConfig.tagline,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm + 2),
                    const StickerStamp(
                      label: AppConfig.buildStage,
                      backgroundColor: AppColors.electricPurple,
                      textColor: AppColors.warmCream,
                      angle: 0,
                      fontSize: 9.8,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: AppColors.lime,
          letterSpacing: 1.15,
        ),
      ),
    );
  }
}

class _PrivacyPoint extends StatelessWidget {
  const _PrivacyPoint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: const Icon(
        Icons.verified_user_rounded,
        size: 19,
        color: AppColors.arcadeMint,
      ),
      title: Text(text, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}
