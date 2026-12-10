import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';

/// Snappy arcade press scale wrapper for interactive poster cards and tiles.
class TactilePress extends StatefulWidget {
  const TactilePress({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.96,
  });

  final Widget child;
  final bool enabled;
  final double pressedScale;

  @override
  State<TactilePress> createState() => _TactilePressState();
}

class _TactilePressState extends State<TactilePress> {
  bool _pressed = false;

  @override
  void didUpdateWidget(covariant TactilePress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pressed) {
      _pressed = false;
    }
  }

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: (_pressed && !reducedMotion) ? widget.pressedScale : 1,
        duration: reducedMotion ? Duration.zero : AppMotion.press,
        curve: _pressed ? Curves.easeOutCubic : AppMotion.arcadeBounce,
        child: widget.child,
      ),
    );
  }
}
