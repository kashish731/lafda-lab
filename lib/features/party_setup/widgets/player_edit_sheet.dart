import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/arcade_button.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../domain/models/party_rules.dart';
import '../../../domain/models/player.dart';
import '../../../domain/models/player_roster.dart';

/// Responsive 4×2 gallery of all 8 curated mascot avatar stickers with glowing
/// active rim, floating lime checkmark badge, and persona names.
class AvatarPickerGrid extends StatelessWidget {
  const AvatarPickerGrid({
    super.key,
    required this.selectedIndex,
    required this.nicknamePreview,
    required this.onSelect,
  });

  final int selectedIndex;
  final String nicknamePreview;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fast = AppMotion.effectiveDuration(context, AppMotion.fast);

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.sm + 2;
        const columns = 4;
        final itemWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < playerAvatarIcons.length; i++)
              SizedBox(
                width: itemWidth,
                child: _AvatarOptionTile(
                  key: Key('avatar-option-$i'),
                  avatarIndex: i,
                  nicknamePreview: nicknamePreview,
                  selected: selectedIndex == i,
                  duration: fast,
                  theme: theme,
                  onTap: () {
                    AppFeedbackScope.maybeRead(context)?.playSelect();
                    onSelect(i);
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AvatarOptionTile extends StatelessWidget {
  const _AvatarOptionTile({
    super.key,
    required this.avatarIndex,
    required this.nicknamePreview,
    required this.selected,
    required this.duration,
    required this.theme,
    required this.onTap,
  });

  final int avatarIndex;
  final String nicknamePreview;
  final bool selected;
  final Duration duration;
  final ThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = playerAvatarColor(avatarIndex);
    final radius = BorderRadius.circular(AppRadius.card - 2);

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: AnimatedScale(
          scale: selected ? 1.04 : 1.0,
          duration: duration,
          curve: AppMotion.arcadeBounce,
          child: AnimatedContainer(
            duration: duration,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: selected
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        accent.withValues(alpha: 0.32),
                        AppColors.surfacePurpleHigh,
                      ],
                    )
                  : null,
              color: selected
                  ? null
                  : AppColors.obsidian.withValues(alpha: 0.48),
              border: Border.all(
                color: selected
                    ? AppColors.lime
                    : Colors.white.withValues(alpha: 0.14),
                width: selected ? 2.0 : 1.0,
              ),
              boxShadow: selected
                  ? [
                      AppShadows.neonGlow(
                        accent,
                        alpha: 0.34,
                        blur: 14,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    PlayerAvatar(
                      nickname: nicknamePreview,
                      avatarIndex: avatarIndex,
                      size: 46,
                      highlighted: selected,
                    ),
                    if (selected)
                      Positioned(
                        right: -3,
                        bottom: -3,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: AppColors.lime,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.obsidian,
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 11,
                            color: AppColors.obsidian,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  playerAvatarNames[avatarIndex],
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 10.8,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? AppColors.lime : AppColors.warmCream,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Modal bottom sheet for editing an existing player's nickname, mascot avatar,
/// or party Host crown, complete with a live animated player badge preview.
Future<void> showEditPlayerSheet({
  required BuildContext context,
  required Player player,
  required bool isHost,
  required NicknameIssue? Function(String rawNickname, int avatarIndex) onSave,
  required String Function(NicknameIssue issue) issueMessage,
  required VoidCallback onMakeHost,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => _EditPlayerSheetContent(
      player: player,
      isHost: isHost,
      onSave: onSave,
      issueMessage: issueMessage,
      onMakeHost: onMakeHost,
    ),
  );
}

class _EditPlayerSheetContent extends StatefulWidget {
  const _EditPlayerSheetContent({
    required this.player,
    required this.isHost,
    required this.onSave,
    required this.issueMessage,
    required this.onMakeHost,
  });

  final Player player;
  final bool isHost;
  final NicknameIssue? Function(String rawNickname, int avatarIndex) onSave;
  final String Function(NicknameIssue issue) issueMessage;
  final VoidCallback onMakeHost;

  @override
  State<_EditPlayerSheetContent> createState() =>
      _EditPlayerSheetContentState();
}

class _EditPlayerSheetContentState extends State<_EditPlayerSheetContent> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.player.nickname,
  );
  late int _avatarIndex = widget.player.avatarIndex;
  NicknameIssue? _issue;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final issue = widget.onSave(_nameController.text, _avatarIndex);
    if (issue != null) {
      setState(() => _issue = issue);
      return;
    }
    AppFeedbackScope.maybeRead(context)?.playSelect();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final accent = playerAvatarColor(_avatarIndex);
    final persona =
        playerAvatarNames[_avatarIndex.abs() % playerAvatarNames.length];

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.xs,
          AppSpacing.screen,
          AppSpacing.lg + bottomInset,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Live reactive player identity badge banner.
              AnimatedContainer(
                duration: AppMotion.effectiveDuration(context, AppMotion.fast),
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.card + 2),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent.withValues(alpha: 0.28),
                      AppColors.surfacePurpleHigh,
                    ],
                  ),
                  border: Border.all(
                    color: (widget.isHost ? AppColors.lime : accent).withValues(
                      alpha: 0.72,
                    ),
                    width: 1.5,
                  ),
                ),
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _nameController,
                  builder: (context, value, _) {
                    final previewName = value.text.trim().isEmpty
                        ? widget.player.nickname
                        : value.text.trim();
                    return Row(
                      children: [
                        PlayerAvatar(
                          nickname: previewName,
                          avatarIndex: _avatarIndex,
                          size: 62,
                          isHost: widget.isHost,
                          highlighted: true,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'EDIT PLAYER',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 9.6,
                                  letterSpacing: 1.1,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                previewName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: AppColors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.isHost
                                    ? '$persona · Party Host'
                                    : persona,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: widget.isHost
                                      ? AppColors.lime
                                      : AppColors.mutedCream,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                key: const Key('edit-player-nickname-field'),
                controller: _nameController,
                maxLength: PartyRules.maxNicknameLength,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onEditingComplete: _submit,
                decoration: InputDecoration(
                  labelText: 'Nickname',
                  counterText: '',
                  errorText: _issue == null
                      ? null
                      : widget.issueMessage(_issue!),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'CHOOSE MASCOT',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  letterSpacing: 1.1,
                  color: AppColors.mutedCream,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AvatarPickerGrid(
                selectedIndex: _avatarIndex,
                nicknamePreview: _nameController.text,
                onSelect: (index) => setState(() => _avatarIndex = index),
              ),
              if (!widget.isHost) ...[
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.lime,
                      side: BorderSide(
                        color: AppColors.lime.withValues(alpha: 0.56),
                        width: 1.3,
                      ),
                    ),
                    onPressed: () {
                      widget.onMakeHost();
                      AppFeedbackScope.maybeRead(context)?.playSelect();
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.workspace_premium_rounded, size: 19),
                    label: const Text('Make Host'),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              ArcadeButton(
                buttonKey: const Key('save-player-button'),
                label: 'Save changes',
                icon: Icons.check_rounded,
                tone: ArcadeTone.lime,
                height: 54,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
