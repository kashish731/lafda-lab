import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../domain/models/party_rules.dart';

/// Avatar picker trigger + nickname field + Add button.
class NicknameInput extends StatelessWidget {
  const NicknameInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.avatarIndex,
    required this.onTapAvatar,
    required this.onSubmit,
    this.errorText,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final int avatarIndex;
  final VoidCallback onTapAvatar;
  final VoidCallback onSubmit;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Tooltip(
            message: 'Choose avatar',
            child: InkWell(
              onTap: enabled
                  ? () {
                      AppFeedbackScope.maybeRead(context)?.playSelect();
                      onTapAvatar();
                    }
                  : null,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: PlayerAvatar(
                  nickname: controller.text,
                  avatarIndex: avatarIndex,
                  size: 44,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: TextField(
            key: const Key('nickname-field'),
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            maxLength: PartyRules.maxNicknameLength,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            enableSuggestions: false,
            onEditingComplete: onSubmit,
            decoration: InputDecoration(
              hintText: enabled ? 'Add a nickname' : 'Party is full',
              errorText: errorText,
              counterText: '',
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          height: AppSizes.primaryButtonHeight,
          child: OutlinedButton.icon(
            onPressed: enabled ? onSubmit : null,
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('Add'),
          ),
        ),
      ],
    );
  }
}
