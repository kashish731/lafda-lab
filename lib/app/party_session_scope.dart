import 'package:material_ui/material_ui.dart';

import 'party_session_controller.dart';

/// Exposes the active [PartySessionController] to descendant screens and
/// rebuilds dependents whenever the session changes.
class PartySessionScope extends InheritedNotifier<PartySessionController> {
  const PartySessionScope({
    super.key,
    required PartySessionController controller,
    required super.child,
  }) : super(notifier: controller);

  static PartySessionController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<PartySessionScope>();
    assert(scope != null, 'No PartySessionScope found in widget tree.');
    return scope!.notifier!;
  }

  /// Reads the controller without subscribing [context] to rebuilds.
  static PartySessionController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<PartySessionScope>();
    assert(scope != null, 'No PartySessionScope found in widget tree.');
    return scope!.notifier!;
  }
}
