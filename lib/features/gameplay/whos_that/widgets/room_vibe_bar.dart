import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/tactile_press.dart';

enum _RoomPulse {
  instant(
    'instant',
    Icons.visibility_rounded,
    'Instant callout',
    AppColors.lime,
  ),
  chaos(
    'chaos',
    Icons.sentiment_very_satisfied_rounded,
    'Pure chaos',
    AppColors.flaskMagenta,
  ),
  debate(
    'debate',
    Icons.local_fire_department_rounded,
    'Heated debate',
    AppColors.coral,
  );

  const _RoomPulse(this.id, this.icon, this.label, this.accent);

  final String id;
  final IconData icon;
  final String label;
  final Color accent;
}

/// Optional studio-audience pulse buzzers displayed under each prompt so the
/// group can set the vibe out loud before launching private pass-the-phone votes.
class RoomVibeBar extends StatefulWidget {
  const RoomVibeBar({super.key, required this.promptId});

  final String promptId;

  @override
  State<RoomVibeBar> createState() => _RoomVibeBarState();
}

class _RoomVibeBarState extends State<RoomVibeBar> {
  _RoomPulse? _selected;

  @override
  void didUpdateWidget(covariant RoomVibeBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.promptId != widget.promptId) {
      _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final motion = AppMotion.effectiveDuration(context, AppMotion.fast);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'ROOM PULSE',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                letterSpacing: 1.3,
                fontSize: 10,
              ),
            ),
            const Spacer(),
            if (_selected != null)
              Flexible(
                child: Text(
                  _selected!.label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: _selected!.accent,
                    fontSize: 9.8,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs + 3),
        Row(
          children: [
            for (final (i, pulse) in _RoomPulse.values.indexed) ...[
              if (i > 0) const SizedBox(width: AppSpacing.xs + 3),
              Expanded(
                child: _PulseBuzzerTile(
                  key: Key('wt-pulse-${pulse.id}'),
                  pulse: pulse,
                  selected: _selected == pulse,
                  duration: motion,
                  onTap: () {
                    AppFeedbackScope.maybeRead(context)?.playSelect();
                    setState(() {
                      _selected = _selected == pulse ? null : pulse;
                    });
                  },
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _PulseBuzzerTile extends StatelessWidget {
  const _PulseBuzzerTile({
    super.key,
    required this.pulse,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final _RoomPulse pulse;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = pulse.accent;
    return Semantics(
      button: true,
      selected: selected,
      label: pulse.label,
      child: TactilePress(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.button + 3),
            child: AnimatedContainer(
              duration: duration,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.button + 3),
                gradient: selected
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          accent.withValues(alpha: 0.34),
                          accent.withValues(alpha: 0.14),
                        ],
                      )
                    : null,
                color: selected ? null : const Color(0xCC1B0F38),
                border: Border.all(
                  color: selected
                      ? accent
                      : Colors.white.withValues(alpha: 0.15),
                  width: selected ? 1.8 : 1.0,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.34),
                          blurRadius: 14,
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    pulse.icon,
                    size: 19,
                    color: selected ? AppColors.white : accent,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    pulse.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: selected ? AppColors.white : AppColors.warmCream,
                      fontWeight: FontWeight.w800,
                      fontSize: 10.8,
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
}
