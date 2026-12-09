import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_config.dart';
import '../../app/app_feedback_scope.dart';
import '../../app/night_recap_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/ambient_backdrop.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/party_brand_mark.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final feedback = AppFeedbackScope.of(context);
    final recap = NightRecapScope.maybeRead(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Settings')),
        body: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              AppSpacing.xl,
            ),
            children: [
              const _SectionLabel('Sound & feel'),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      key: const Key('settings-sound-toggle'),
                      value: feedback.soundEnabled,
                      onChanged: feedback.setSoundEnabled,
                      title: const Text('Sound effects'),
                      subtitle: const Text(
                        'Subtle bottle spin ticks, taps and reveal chimes.',
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      key: const Key('settings-haptics-toggle'),
                      value: feedback.hapticsEnabled,
                      onChanged: feedback.setHapticsEnabled,
                      title: const Text('Haptics'),
                      subtitle: const Text(
                        'Tactile feedback on bottle spins, votes and reveals.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const _SectionLabel('Saved on this phone'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      key: const Key('settings-open-recap-tile'),
                      leading: Icon(
                        Icons.auto_awesome_rounded,
                        color: scheme.tertiary,
                      ),
                      title: const Text('Night Recap'),
                      subtitle: Text(
                        recap == null || recap.isEmpty
                            ? 'Saved preferences stay on-device. No games logged yet.'
                            : '${recap.totalGamesPlayed} '
                                  '${recap.totalGamesPlayed == 1 ? 'game' : 'games'} '
                                  'saved locally on this phone.',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        feedback.playButtonTap();
                        context.push(AppRoutes.recap);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const _SectionLabel('Privacy'),
              Card(
                child: Column(
                  children: [
                    const _PrivacyPoint('No account or sign-up needed.'),
                    Divider(
                      height: 1,
                      color: scheme.outline.withValues(alpha: 0.5),
                    ),
                    const _PrivacyPoint(
                      'Nicknames only. No real names required.',
                    ),
                    Divider(
                      height: 1,
                      color: scheme.outline.withValues(alpha: 0.5),
                    ),
                    const _PrivacyPoint('No ads, analytics or tracking.'),
                    Divider(
                      height: 1,
                      color: scheme.outline.withValues(alpha: 0.5),
                    ),
                    const _PrivacyPoint(
                      'No camera, microphone, contacts or location access.',
                    ),
                    Divider(
                      height: 1,
                      color: scheme.outline.withValues(alpha: 0.5),
                    ),
                    const _PrivacyPoint(
                      'Nothing is uploaded or shared automatically.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const _SectionLabel('About'),
              Card(
                child: ListTile(
                  title: const Text(AppConfig.appName),
                  subtitle: const Text(
                    '${AppConfig.tagline}\n${AppConfig.buildStage}',
                  ),
                  isThreeLine: true,
                  trailing: const PartyBrandMark(
                    iconSize: 42,
                    showWordmark: false,
                  ),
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
          color: theme.colorScheme.onSurfaceVariant,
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
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      dense: true,
      leading: Icon(
        Icons.verified_user_outlined,
        size: 20,
        color: scheme.tertiary,
      ),
      title: Text(text, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}
