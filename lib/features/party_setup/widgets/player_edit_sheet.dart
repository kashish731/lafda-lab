import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../domain/models/party_rules.dart';
import '../../../domain/models/player.dart';
import '../../../domain/models/player_roster.dart';

/// Grid of 8 curated player avatar options.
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
    final scheme = theme.colorScheme;

    return Wrap(
      spacing: AppSpacing.sm + 2,
      runSpacing: AppSpacing.sm + 2,
      children: [
        for (var i = 0; i < playerAvatarIcons.length; i++)
          InkWell(
            key: Key('avatar-option-$i'),
            onTap: () {
              AppFeedbackScope.maybeRead(context)?.playSelect();
              onSelect(i);
            },
            borderRadius: BorderRadius.circular(AppRadius.button),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 72,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: selectedIndex == i
                    ? scheme.surfaceContainerHigh
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.button),
                border: Border.all(
                  color: selectedIndex == i
                      ? AppColors.lime
                      : scheme.outline.withValues(alpha: 0.6),
                  width: selectedIndex == i ? 1.8 : 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PlayerAvatar(
                    nickname: nicknamePreview,
                    avatarIndex: i,
                    size: 38,
                    highlighted: selectedIndex == i,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    playerAvatarNames[i],
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Modal bottom sheet for editing an existing player's nickname, avatar, or host status.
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
              Text('Edit player', style: theme.textTheme.headlineSmall),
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
                'AVATAR',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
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
                    onPressed: () {
                      widget.onMakeHost();
                      AppFeedbackScope.maybeRead(context)?.playSelect();
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.star_rounded, size: 18),
                    label: const Text('Make Host'),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('save-player-button'),
                  onPressed: _submit,
                  child: const Text('Save changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
