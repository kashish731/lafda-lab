import 'package:material_ui/material_ui.dart';

import '../core/feedback/app_feedback.dart';

/// Exposes [AppFeedbackController] to screens and settings.
class AppFeedbackScope extends InheritedNotifier<AppFeedbackController> {
  const AppFeedbackScope({
    super.key,
    required AppFeedbackController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppFeedbackController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppFeedbackScope>();
    assert(scope != null, 'No AppFeedbackScope found in widget tree.');
    return scope!.notifier!;
  }

  /// Reads the controller without subscribing [context] to rebuilds.
  /// Returns `null` if used in isolated widget tests without a root scope.
  static AppFeedbackController? maybeRead(BuildContext context) {
    return context.getInheritedWidgetOfExactType<AppFeedbackScope>()?.notifier;
  }
}
