import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Playful slightly tilted comic-arcade label stamp (`SPIN & FATE`,
/// `ROAST VOTE`, `CLASSIFIED`, `UNANIMOUS`, `HOT SEAT`, etc.).
class StickerStamp extends StatelessWidget {
  const StickerStamp({
    super.key,
    required this.label,
    required this.backgroundColor,
    this.textColor,
    this.angle = -0.032,
    this.fontSize = 10.5,
    this.icon,
    this.outlined = false,
  });

  final String label;
  final Color backgroundColor;
  final Color? textColor;
  final double angle;
  final double fontSize;
  final IconData? icon;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final fg =
        textColor ??
        (outlined
            ? backgroundColor
            : (backgroundColor.computeLuminance() > 0.34
                  ? AppColors.obsidian
                  : AppColors.warmCream));

    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: 3.5,
        ),
        decoration: BoxDecoration(
          color: outlined
              ? AppColors.obsidian.withValues(alpha: 0.88)
              : backgroundColor,
          borderRadius: BorderRadius.circular(AppRadius.sm - 2),
          border: Border.all(
            color: outlined
                ? backgroundColor
                : AppColors.obsidian.withValues(alpha: 0.72),
            width: outlined ? 1.6 : 1.1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x88090612),
              offset: Offset(0, 2),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: fontSize + 2.5, color: fg),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                  height: 1.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
