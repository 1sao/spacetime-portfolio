import 'package:flutter/widgets.dart';

/// The kinds of device that an app demo runs on.
enum DeviceKind {
  /// A common Android phone, upright.
  phone(screenSize: Size(360, 780)),

  /// A landscape Android tablet.
  tablet(screenSize: Size(1280, 800));

  const DeviceKind({required this.screenSize});

  /// The size of the screen that the app lays out in, in logical pixels.
  final Size screenSize;
}
