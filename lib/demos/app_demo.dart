import 'package:flutter/widgets.dart';

import 'demo_moment.dart';
import 'device_kind.dart';
import 'moment_controller.dart';

/// An app demo that runs in a device on the reading screen.
abstract class AppDemo<M extends DemoMoment> {
  const AppDemo();

  /// A short name that analytics reports show.
  String get id;

  DeviceKind get device;

  /// One short line under the device.
  String get note;

  /// What the demo shows, for screen readers.
  String get semanticLabel;

  /// Whether the visitor can tap and scroll the app.
  bool get isInteractive => true;

  List<M> get moments;

  /// Makes the controller that [buildScreen] takes.
  MomentController<M> createMomentController() => MomentController<M>();

  /// Builds the app's screen, which lays out at [device]'s screen size.
  /// [momentController] plays the demo's [moments] on it.
  Widget buildScreen(MomentController<M> momentController);
}
