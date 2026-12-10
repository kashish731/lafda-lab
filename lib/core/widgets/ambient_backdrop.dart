import 'package:material_ui/material_ui.dart';

import 'stage_backdrop.dart';

/// Atmospheric neon backdrop behind primary screens.
///
/// Wraps [StageBackdrop] so existing callers (including Companion Mode) stay
/// source-compatible while automatically inheriting the deeper neon canvas.
class AmbientBackdrop extends StatelessWidget {
  const AmbientBackdrop({
    super.key,
    required this.child,
    this.stage = StageTheme.hub,
    this.accentColor,
    this.secondaryGlow,
  });

  final Widget child;
  final StageTheme stage;
  final Color? accentColor;
  final Color? secondaryGlow;

  @override
  Widget build(BuildContext context) {
    return StageBackdrop(
      stage: stage,
      accentOverride: accentColor,
      secondaryOverride: secondaryGlow,
      child: child,
    );
  }
}
