import 'package:material_ui/material_ui.dart';

import 'night_recap_controller.dart';

/// Exposes [NightRecapController] to Home, Lobby, Settings, and gameplay views.
class NightRecapScope extends InheritedNotifier<NightRecapController> {
  const NightRecapScope({
    super.key,
    required NightRecapController controller,
    required super.child,
  }) : super(notifier: controller);

  static NightRecapController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<NightRecapScope>();
    assert(scope != null, 'No NightRecapScope found in context.');
    return scope!.notifier!;
  }

  /// Subscribes to [NightRecapController] when mounted above [context],
  /// returning `null` otherwise (e.g. isolated screen previews).
  static NightRecapController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NightRecapScope>()?.notifier;

  static NightRecapController? maybeRead(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<NightRecapScope>();
    final scope = element?.widget as NightRecapScope?;
    return scope?.notifier;
  }
}
