import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Icon tile: solid accent background with a contrasting foreground.
class AccentIconTile extends StatelessWidget {
  const AccentIconTile({
    super.key,
    required this.icon,
    required this.color,
    this.size = 52,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final foreground = color.computeLuminance() > 0.3
        ? AppColors.midnight
        : AppColors.white;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, color: foreground, size: size * 0.5),
    );
  }
}
