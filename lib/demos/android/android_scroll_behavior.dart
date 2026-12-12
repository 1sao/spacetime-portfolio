import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Scrolls as on an Android phone, whatever the visitor's platform: a
/// stretch at the ends and no scrollbars. A mouse drag scrolls too, because
/// a visitor at a desktop may drag a phone's screen with the mouse.
class AndroidScrollBehavior extends MaterialScrollBehavior {
  const AndroidScrollBehavior();

  @override
  TargetPlatform getPlatform(BuildContext context) => .android;

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
