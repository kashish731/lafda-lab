import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Centres content and caps its width so layouts stay readable on wide
/// screens while filling typical phone widths.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      // Size to the child's height so this also works in unbounded slots
      // such as Scaffold.bottomNavigationBar.
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        child: child,
      ),
    );
  }
}
