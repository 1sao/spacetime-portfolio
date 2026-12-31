import 'package:flutter/widgets.dart';

import '../viewport/window_size.dart';
import 'device_kind.dart';

/// An app demo that runs in a device on the reading screen.
abstract class AppDemo {
  const AppDemo();

  /// A short name that analytics reports show.
  String get id;

  DeviceKind get device;

  /// The size that the app's screen lays out at, in logical pixels.
  Size screenSizeFor(WindowSize window) => device.screenSize;

  /// Shows under the device, above the [note].
  Widget? get control => null;

  /// One short line under the device.
  String? get note => null;

  /// What the demo shows, for screen readers.
  String get semanticLabel;

  /// Whether the visitor can tap and scroll the app.
  bool get isInteractive => true;

  /// Builds the app's screen, which lays out at [screenSizeFor].
  /// [hasBeenSeen] turns true once, when the visitor has seen the device. The
  /// app can then play one short animation, but not with reduced motion.
  Widget buildScreen({required bool hasBeenSeen});
}
