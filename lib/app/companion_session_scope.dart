import 'package:material_ui/material_ui.dart';

import 'companion_session_controller.dart';

/// Exposes the shared [CompanionSessionController] across the widget tree.
class CompanionSessionScope
    extends InheritedNotifier<CompanionSessionController> {
  const CompanionSessionScope({
    super.key,
    required CompanionSessionController controller,
    required super.child,
  }) : super(notifier: controller);

  static CompanionSessionController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<CompanionSessionScope>();
    assert(scope != null, 'No CompanionSessionScope found in context.');
    return scope!.notifier!;
  }

  static CompanionSessionController read(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<CompanionSessionScope>();
    final scope = element?.widget as CompanionSessionScope?;
    assert(scope != null, 'No CompanionSessionScope found in context.');
    return scope!.notifier!;
  }
}
