import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/assets/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../domain/models/game_definition.dart';

/// Bespoke classified detective case-file discovery showcase for *The Impostor*.
///
/// Styled as a physical notched noir dossier in deep dark-violet and obsidian
/// hues — featuring a top folder tab, pinned tilted suspect mugshot photo,
/// dashed evidence connector, redacted secret-word marker, suspect chips,
/// bordered ink `CLASSIFIED` stamp, and side-by-side Crew vs. Impostor briefs.
class ImpostorShowcaseCard extends StatefulWidget {
  const ImpostorShowcaseCard({
    super.key,
    required this.game,
    required this.selected,
    required this.onSelect,
    required this.onPreview,
    required this.onPlay,
  });

  final GameDefinition game;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onPreview;
  final VoidCallback onPlay;

  @override
  State<ImpostorShowcaseCard> createState() => _ImpostorShowcaseCardState();
}

class _ImpostorShowcaseCardState extends State<ImpostorShowcaseCard> {
  static const _dossierViolet = Color(0xFF9F7BFF);
  static const _dossierDeep = Color(0xFF100B1D);
  static const _dossierBorder = Color(0xFF4F3A82);
  static const _stampCrimson = Color(0xFFFF6B6B);

  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = widget.selected;
    final standard = AppMotion.effectiveDuration(context, AppMotion.standard);
    final borderColor = selected
        ? _dossierViolet
        : (_hovered ? _dossierViolet.withValues(alpha: 0.78) : _dossierBorder);

    return Semantics(
      selected: selected,
      label: '${widget.game.title}. ${widget.game.tagline}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: TactilePress(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Notched physical manila-noir dossier folder tab.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: AnimatedContainer(
                        duration: standard,
                        padding: const EdgeInsets.fromLTRB(12, 6, 14, 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1C1333),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12),
                          ),
                          border: Border(
                            top: BorderSide(
                              color: borderColor,
                              width: selected ? 2.2 : 1.3,
                            ),
                            left: BorderSide(
                              color: borderColor,
                              width: selected ? 2.2 : 1.3,
                            ),
                            right: BorderSide(
                              color: borderColor,
                              width: selected ? 2.2 : 1.3,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.folder_special_rounded,
                              size: 13,
                              color: selected ? AppColors.lime : _dossierViolet,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'CASE FILE #03 · EYES ONLY',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 9.2,
                                  letterSpacing: 1.05,
                                  color: selected
                                      ? AppColors.lime
                                      : AppColors.warmCream,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(right: 6, bottom: 3),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: _dossierViolet,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'ACTIVE',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 9.2,
                                letterSpacing: 0.9,
                                color: _dossierViolet,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                // Main sharp-shouldered classified dossier body.
                AnimatedContainer(
                  key: const Key('library-card-impostor'),
                  duration: standard,
                  curve: AppMotion.standardCurve,
                  decoration: BoxDecoration(
                    color: _dossierDeep,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(18),
                      bottomLeft: Radius.circular(18),
                      bottomRight: Radius.circular(18),
                    ),
                    border: Border.all(
                      color: borderColor,
                      width: selected ? 2.3 : 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: selected
                            ? const Color(0xFF281658)
                            : const Color(0xFF06040C),
                        offset: Offset(0, selected ? 5.5 : 4),
                        blurRadius: 0,
                      ),
                      AppShadows.neonGlow(
                        _dossierViolet,
                        alpha: selected ? 0.34 : (_hovered ? 0.22 : 0.12),
                        blur: selected ? 28 : 18,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          AppFeedbackScope.maybeRead(context)?.playSelect();
                          widget.onSelect();
                        },
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Opacity(
                                opacity: 0.28,
                                child: Image.asset(
                                  AppAssets.bgImpostorLab,
                                  fit: BoxFit.cover,
                                  alignment: Alignment.topCenter,
                                  filterQuality: FilterQuality.medium,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                            // Moody violet-obsidian detective desk wash.
                            const Positioned.fill(
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xD81B1232),
                                        Color(0xE60E0A1B),
                                        Color(0xF5090712),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // Faint evidence-board grid + dashed red clue thread.
                            const Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: 196,
                              child: IgnorePointer(
                                child: RepaintBoundary(
                                  child: CustomPaint(
                                    painter: _EvidenceBoardPainter(),
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.md + 2),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Top evidence layout: dossier meta left + taped mugshot right.
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Transform.rotate(
                                              angle: -0.055,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: _stampCrimson
                                                      .withValues(alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                  border: Border.all(
                                                    color: _stampCrimson,
                                                    width: 1.6,
                                                  ),
                                                ),
                                                child: Text(
                                                  'CLASSIFIED',
                                                  style: theme
                                                      .textTheme
                                                      .labelSmall
                                                      ?.copyWith(
                                                        fontSize: 9.8,
                                                        letterSpacing: 1.6,
                                                        color: _stampCrimson,
                                                      ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            const _DossierLine(
                                              label: 'THREAT',
                                              value: '1 hidden impostor',
                                            ),
                                            const SizedBox(height: 4),
                                            const _DossierLine(
                                              label: 'DECKS',
                                              value: '24 secret packs',
                                            ),
                                            const SizedBox(height: 8),
                                            // Redacted secret-word strip.
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppColors.obsidian,
                                                borderRadius:
                                                    BorderRadius.circular(5),
                                                border: Border.all(
                                                  color: _dossierViolet
                                                      .withValues(alpha: 0.55),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    'WORD: ',
                                                    style: theme
                                                        .textTheme
                                                        .labelSmall
                                                        ?.copyWith(
                                                          fontSize: 8.8,
                                                          color: _dossierViolet,
                                                        ),
                                                  ),
                                                  Container(
                                                    width: 56,
                                                    height: 8,
                                                    decoration: BoxDecoration(
                                                      color: AppColors.warmCream
                                                          .withValues(
                                                            alpha: 0.22,
                                                          ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            2,
                                                          ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            // Suspect mug tokens linked visually.
                                            const ExcludeSemantics(
                                              child: Wrap(
                                                spacing: 6,
                                                runSpacing: 6,
                                                children: [
                                                  _SuspectToken(
                                                    avatarIndex: 5,
                                                    code: 'S-01',
                                                  ),
                                                  _SuspectToken(
                                                    avatarIndex: 3,
                                                    code: 'S-02',
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm + 4),
                                      // Tilted taped Polaroid evidence snapshot.
                                      ExcludeSemantics(
                                        child: AnimatedRotation(
                                          turns: (selected || _hovered)
                                              ? 0.014
                                              : 0.008,
                                          duration: standard,
                                          curve: AppMotion.arcadeBounce,
                                          child: const _EvidencePolaroid(),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  Container(
                                    height: 1,
                                    color: _dossierViolet.withValues(
                                      alpha: 0.22,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.sm + 4),

                                  // Noir title & blurb.
                                  Text(
                                    widget.game.title,
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                          fontSize: 26,
                                          height: 1.04,
                                          letterSpacing: -0.3,
                                          color: AppColors.white,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Everyone shares the secret word except one '
                                    'smooth liar. Trade clues, question alibis, '
                                    'and guard against a last-chance guess.',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: AppColors.mutedCream,
                                      height: 1.36,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.sm + 4),

                                  // Dual Crew vs. Impostor split role tiles.
                                  const Row(
                                    children: [
                                      Expanded(
                                        child: _RoleBriefTile(
                                          icon: Icons.verified_user_rounded,
                                          role: 'CREW',
                                          detail: 'Spot the bluff',
                                          accent: AppColors.arcadeMint,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: _RoleBriefTile(
                                          icon: Icons.masks_rounded,
                                          role: 'IMPOSTOR',
                                          detail: '6-word final guess',
                                          accent: _dossierViolet,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.md),

                                  // Dossier footer bar.
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${widget.game.minPlayers}–${widget.game.maxPlayers} '
                                          'players · 1 liar',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                fontSize: 11.4,
                                                color: AppColors.subtleCream,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      InkWell(
                                        key: const Key(
                                          'library-preview-impostor',
                                        ),
                                        onTap: () {
                                          AppFeedbackScope.maybeRead(context)
                                              ?.playSelect();
                                          widget.onPreview();
                                        },
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 11,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _dossierViolet.withValues(
                                              alpha: 0.14,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: _dossierViolet.withValues(
                                                alpha: 0.52,
                                              ),
                                            ),
                                          ),
                                          child: Text(
                                            'Dossier',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  fontSize: 10.2,
                                                  letterSpacing: 0.4,
                                                  color: AppColors.warmCream,
                                                ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      InkWell(
                                        key: const Key('library-play-impostor'),
                                        onTap: () {
                                          AppFeedbackScope.maybeRead(context)
                                              ?.playButtonTap();
                                          widget.onPlay();
                                        },
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 13,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Color(0xFFB394FF),
                                                AppColors.electricPurple,
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            boxShadow: [
                                              AppShadows.stickerDrop,
                                              AppShadows.neonGlow(
                                                _dossierViolet,
                                                alpha: 0.42,
                                                blur: 12,
                                                offset: const Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'INVESTIGATE',
                                                style: theme
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      fontSize: 9.8,
                                                      letterSpacing: 0.7,
                                                      color: AppColors.white,
                                                    ),
                                              ),
                                              const SizedBox(width: 2),
                                              const Icon(
                                                Icons.arrow_forward_rounded,
                                                size: 13,
                                                color: AppColors.white,
                                              ),
                                            ],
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
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EvidencePolaroid extends StatelessWidget {
  const _EvidencePolaroid();

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: 118,
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
          decoration: BoxDecoration(
            color: AppColors.warmCream,
            borderRadius: BorderRadius.circular(6),
            boxShadow: const [
              BoxShadow(
                color: Color(0xCC040208),
                offset: Offset(0, 8),
                blurRadius: 16,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  width: 106,
                  height: 114,
                  child: Image.asset(
                    AppAssets.posterImpostor,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.62, -0.2),
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.obsidian,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.person_search_rounded,
                        size: 40,
                        color: AppColors.lime,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'SUBJECT · ???',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 8.6,
                  letterSpacing: 1.0,
                  color: AppColors.obsidian,
                ),
              ),
            ],
          ),
        ),
        // Translucent masking-tape tab pinning the snapshot to the case file.
        Positioned(
          top: -7,
          child: Transform.rotate(
            angle: -0.09,
            child: Container(
              width: 44,
              height: 13,
              decoration: BoxDecoration(
                color: const Color(0xAA9F7BFF),
                borderRadius: BorderRadius.circular(2),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.35),
                  width: 0.7,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SuspectToken extends StatelessWidget {
  const _SuspectToken({required this.avatarIndex, required this.code});

  final int avatarIndex;
  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(3, 3, 7, 3),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PlayerAvatar(
            nickname: playerAvatarNames[avatarIndex],
            avatarIndex: avatarIndex,
            size: 22,
          ),
          const SizedBox(width: 5),
          Text(
            code,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 8.8,
              color: AppColors.mutedCream,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _DossierLine extends StatelessWidget {
  const _DossierLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          '$label: ',
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 9.2,
            letterSpacing: 0.8,
            color: const Color(0xFF9F7BFF),
          ),
        ),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11.4,
              color: AppColors.warmCream,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _RoleBriefTile extends StatelessWidget {
  const _RoleBriefTile({
    required this.icon,
    required this.role,
    required this.detail,
    required this.accent,
  });

  final IconData icon;
  final String role;
  final String detail;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(10),
        border: Border(left: BorderSide(color: accent, width: 3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: accent),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  role,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 9.2,
                    color: accent,
                    letterSpacing: 0.9,
                  ),
                ),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: AppColors.warmCream.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EvidenceBoardPainter extends CustomPainter {
  const _EvidenceBoardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final radarCenter = Offset(size.width * 0.78, size.height * 0.42);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (var i = 1; i <= 3; i++) {
      ring.color = const Color(0xFF9F7BFF).withValues(alpha: 0.16 - i * 0.035);
      canvas.drawCircle(radarCenter, 34.0 * i, ring);
    }

    // Subtle detective red-thread link between the suspect tokens and Polaroid.
    final start = Offset(size.width * 0.38, size.height * 0.70);
    final end = Offset(size.width * 0.66, size.height * 0.42);
    final linePaint = Paint()
      ..color = const Color(0xFFFF6B6B).withValues(alpha: 0.48)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    const segments = 9;
    for (var i = 0; i < segments; i += 2) {
      final p1 = Offset.lerp(start, end, i / segments)!;
      final p2 = Offset.lerp(start, end, (i + 1) / segments)!;
      canvas.drawLine(p1, p2, linePaint);
    }
    canvas.drawCircle(start, 2.8, Paint()..color = const Color(0xFFFF6B6B));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
