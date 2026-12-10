import 'package:material_ui/material_ui.dart';

import '../assets/app_assets.dart';
import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../theme/app_motion.dart';
import '../theme/app_shadows.dart';

/// Curated avatar icon badges for player personalisation.
const List<IconData> playerAvatarIcons = [
  Icons.bolt_rounded,
  Icons.local_fire_department_rounded,
  Icons.auto_awesome_rounded,
  Icons.nightlight_round,
  Icons.headphones_rounded,
  Icons.theater_comedy_rounded,
  Icons.casino_rounded,
  Icons.rocket_launch_rounded,
];

const List<String> playerAvatarNames = [
  'Spark',
  'Flame',
  'Star',
  'Night Owl',
  'DJ',
  'Wildcard',
  'Lucky',
  'Chaos',
];

/// Returns the deterministic primary colour for [avatarIndex].
Color playerAvatarColor(int avatarIndex) {
  final safeIndex = avatarIndex.abs() % AppColors.avatarPalette.length;
  return AppColors.avatarPalette[safeIndex];
}

Color _playerAvatarDeepColor(int avatarIndex) {
  final safeIndex = avatarIndex.abs() % AppGradients.avatarDeepTones.length;
  return AppGradients.avatarDeepTones[safeIndex];
}

/// Returns the icon fallback for [avatarIndex].
IconData playerAvatarIcon(int avatarIndex) {
  final safeIndex = avatarIndex.abs() % playerAvatarIcons.length;
  return playerAvatarIcons[safeIndex];
}

/// Returns the illustrated circular mascot avatar asset path for [avatarIndex].
String playerAvatarAsset(int avatarIndex) =>
    AppAssets.playerAvatar(avatarIndex);

/// Glossy comic-sticker player avatar with layered radial gradient fill,
/// specular glass shine, crisp Warm Cream / Neon Lime sticker rim, drop depth,
/// and a tilted custom-painted Neon Lime crown for the party Host.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.nickname,
    required this.avatarIndex,
    this.size = 40,
    this.isHost = false,
    this.highlighted = false,
    this.showIcon = true,
  });

  final String nickname;
  final int avatarIndex;
  final double size;
  final bool isHost;
  final bool highlighted;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final bg = playerAvatarColor(avatarIndex);
    final deep = _playerAvatarDeepColor(avatarIndex);
    final fg = bg.computeLuminance() > 0.36
        ? AppColors.obsidian
        : AppColors.white;
    final initial = nickname.isEmpty
        ? '?'
        : String.fromCharCode(nickname.runes.first).toUpperCase();
    final rimWidth = highlighted
        ? (size >= 48 ? 3.2 : 2.6)
        : (size >= 40 ? 2.2 : 1.6);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: AppMotion.effectiveDuration(context, AppMotion.standard),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppGradients.avatarDisc(bg, deep),
            border: Border.all(
              color: highlighted
                  ? AppColors.lime
                  : AppColors.warmCream.withValues(alpha: 0.9),
              width: rimWidth,
            ),
            boxShadow: AppShadows.avatarSticker(
              accent: bg,
              highlighted: highlighted,
            ),
          ),
          child: ClipOval(
            child: Stack(
              fit: StackFit.expand,
              alignment: Alignment.center,
              children: [
                if (showIcon)
                  Image.asset(
                    playerAvatarAsset(avatarIndex),
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) => Center(
                      child: Icon(
                        playerAvatarIcon(avatarIndex),
                        color: fg,
                        size: size * 0.52,
                        shadows: fg == AppColors.white
                            ? AppShadows.iconDepth
                            : null,
                      ),
                    ),
                  )
                else
                  Center(
                    child: Text(
                      initial,
                      style: TextStyle(
                        color: fg,
                        fontSize: size * 0.44,
                        fontWeight: FontWeight.w900,
                        fontVariations: const [FontVariation.weight(900)],
                      ),
                    ),
                  ),
                // Soft upper glass sheen arc tying avatar stickers into the UI.
                Positioned(
                  top: -size * 0.38,
                  left: size * 0.08,
                  right: size * 0.08,
                  height: size * 0.58,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(
                          alpha: showIcon ? 0.13 : 0.22,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isHost)
          Positioned(
            right: -size * 0.08,
            top: -size * 0.14,
            child: Transform.rotate(
              angle: 0.24,
              child: SizedBox(
                width: size * 0.48,
                height: size * 0.36,
                child: CustomPaint(painter: _HostCrownPainter()),
              ),
            ),
          ),
      ],
    );
  }
}

class _HostCrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final crown = Path()
      ..moveTo(w * 0.10, h * 0.86)
      ..lineTo(w * 0.04, h * 0.24)
      ..lineTo(w * 0.32, h * 0.52)
      ..lineTo(w * 0.50, h * 0.08)
      ..lineTo(w * 0.68, h * 0.52)
      ..lineTo(w * 0.96, h * 0.24)
      ..lineTo(w * 0.90, h * 0.86)
      ..close();

    canvas.drawPath(crown, Paint()..color = AppColors.lime);
    canvas.drawPath(
      crown,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.obsidian,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
