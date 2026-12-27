import 'package:flutter/widgets.dart';

import '../../viewport/window_size.dart';
import '../app_demo.dart';
import '../device_kind.dart';
import 'website_screen.dart';

/// This website, on a tablet with the shape of the visitor's window.
class WebsiteDemo extends AppDemo {
  const WebsiteDemo();

  @override
  String get id => 'website';

  @override
  DeviceKind get device => .tablet;

  @override
  Size screenSizeFor(WindowSize window) => applyBoxFit(
    .contain,
    Size(window.width, window.smallHeight),
    device.screenSize,
  ).destination;

  @override
  String get note => 'This page, live.';

  @override
  String get semanticLabel =>
      'A tablet that shows this page, live, with the same tablet in it.';

  @override
  bool get isInteractive => false;

  @override
  Widget buildScreen({required bool hasBeenSeen}) => const WebsiteScreen();
}
