import 'dart:math' as math;

import 'package:flutter/widget_previews.dart';
import 'package:material_ui/material_ui.dart';

import '../../../demos/android/android_screen.dart';
import '../../../demos/device_kind.dart';
import '../../../demos/loyalty/loyalty_screen.dart';
import '../../../demos/truck_tablet/launcher_screen.dart';
import '../../previews.dart';
import 'demo_placement.dart';

/// How a drawn device faces the visitor.
enum DevicePose {
  /// Straight at the visitor.
  front(turn: 0, leftSideDepth: 0, rightSideDepth: 0),

  /// Turned a little to the visitor's left, so that its right side shows.
  turnedLeft(turn: 0.12, leftSideDepth: 0, rightSideDepth: 5),

  /// Turned a little to the visitor's right, so that its left side shows.
  turnedRight(turn: -0.12, leftSideDepth: 5, rightSideDepth: 0);

  const DevicePose({
    required this.turn,
    required this.leftSideDepth,
    required this.rightSideDepth,
  });

  /// The turn about the vertical axis, in radians. A positive turn shows
  /// the device's right side.
  final double turn;

  /// How much of the device's left side shows, in logical pixels of a
  /// [DeviceFrame] at its own size.
  final double leftSideDepth;

  /// How much of the device's right side shows, in logical pixels of a
  /// [DeviceFrame] at its own size.
  final double rightSideDepth;

  /// How far the visitor's eye is from a [DeviceFrame] at its own size, in
  /// logical pixels.
  static const _eyeDistance = 1100.0;

  /// How the device faces the screen
  static DevicePose of(DemoPlacement placement) => switch (placement) {
    .leftOfText => turnedRight,
    .rightOfText => turnedLeft,
    .aboveText => front,
  };

  /// Turns a device by [turn] in perspective, or anything that lies in the
  /// device's plane. [scale] is the device's size on the screen over its
  /// [DeviceFrame]'s own size; it keeps the perspective the same at each
  /// size.
  Matrix4 transform({required double scale}) {
    assert(scale > 0);
    return Matrix4.identity()
      // Make far points smaller. Without this, a turn only makes the device
      // narrower.
      ..setEntry(3, 2, 1 / (_eyeDistance * scale))
      ..rotateY(turn);
  }
}

/// A drawn Android device in [pose] that shows [screen] at [screenSize], in
/// logical pixels. The device grows and shrinks with its screen. Its size is
/// [sizeOf].
class DeviceFrame extends StatelessWidget {
  const DeviceFrame({
    super.key,
    required this.device,
    required this.pose,
    required this.screenSize,
    required this.screen,
  });

  final DeviceKind device;
  final DevicePose pose;
  final Size screenSize;
  final Widget screen;

  /// The size of the drawing in logical pixels: the device's front, the side
  /// that shows in [pose] and the buttons.
  static Size sizeOf(DeviceKind device, DevicePose pose, Size screenSize) {
    final body = device.bodySizeAround(screenSize);
    return Size(
      body.width +
          math.max(
            pose.leftSideDepth,
            pose.rightSideDepth + device.buttonDepth,
          ),
      body.height,
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = device.bodySizeAround(screenSize);
    // Move the back to the right to show the device's right side, and the
    // front to the right to show its left side.
    final backOffsetX = pose.rightSideDepth;
    final frontOffsetX = pose.leftSideDepth;
    return SizedBox.fromSize(
      size: sizeOf(device, pose, screenSize),
      // Draw the device in a layer of its own, then turn the layer. This is
      // faster, even with no turn (measured in Chrome).
      child: Transform(
        filterQuality: .medium,
        alignment: .center,
        transform: pose.transform(scale: 1),
        child: Stack(
          children: [
            if (pose != .front)
              Positioned(
                left: backOffsetX,
                top: 0,
                width: body.width,
                height: body.height,
                child: _Shape(color: _sideColor, radius: device.cornerRadius),
              ),
            for (final (:top, :height) in device.buttons)
              Positioned(
                left: backOffsetX + body.width - device.buttonDepth,
                top: top,
                width: 2 * device.buttonDepth,
                height: height,
                child: _Shape(color: _buttonColor, radius: device.buttonDepth),
              ),
            Positioned(
              // Keep the demo's state, such as its scroll offsets, when the
              // pose changes the number of children.
              key: const ValueKey('front'),
              left: frontOffsetX,
              top: 0,
              width: body.width,
              height: body.height,
              child: _Front(
                device: device,
                screen: AndroidScreen(size: screenSize, child: screen),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Front extends StatelessWidget {
  const _Front({required this.device, required this.screen});

  final DeviceKind device;
  final Widget screen;

  static const _cameraDiameter = 11.0;
  static const _screenBorderWidth = 2.0;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: _frontColor,
      borderRadius: .circular(device.cornerRadius),
      border: .all(color: _rimColor),
    ),
    child: Stack(
      children: [
        Padding(
          padding: .all(device.bezel),
          // Clip the screen with a hard edge, and cover its jagged corners
          // with a smooth border in the front's color. With a smooth clip
          // here, each clip inside [screen] needs GPU programs that are slow
          // to compile, and the page freezes when the device first shows.
          child: DecoratedBox(
            position: .foreground,
            decoration: BoxDecoration(
              borderRadius: .circular(device.screenCornerRadius),
              border: .all(
                color: _frontColor,
                width: _screenBorderWidth,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
            ),
            child: ClipRRect(
              clipBehavior: .hardEdge,
              // Take the screen's corners under the border. Without this, a
              // gap can show between them.
              borderRadius: .circular(
                device.screenCornerRadius - _screenBorderWidth,
              ),
              child: ColoredBox(
                color: _screenOffColor,
                child: RepaintBoundary(child: screen),
              ),
            ),
          ),
        ),
        Positioned(
          top: switch (device) {
            // A punch hole in the phone's status bar.
            .phone => device.bezel + 12,
            // A lens in the middle of the tablet's top bezel.
            .tablet => (device.bezel - _cameraDiameter) / 2,
          },
          left: 0,
          right: 0,
          child: const Center(
            child: SizedBox.square(
              dimension: _cameraDiameter,
              child: DecoratedBox(
                decoration: BoxDecoration(color: _cameraColor, shape: .circle),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Shape extends StatelessWidget {
  const _Shape({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: color, borderRadius: .circular(radius)),
  );
}

extension on DeviceKind {
  /// The width of the frame around the screen.
  double get bezel => switch (this) {
    .phone => 9,
    .tablet => 22,
  };

  /// The corner radius of the device's front.
  double get cornerRadius => switch (this) {
    .phone => 46,
    .tablet => 34,
  };

  double get screenCornerRadius => cornerRadius - bezel;

  /// The buttons on the right side: the distance of each from the device's
  /// top edge, and its height.
  List<({double top, double height})> get buttons => switch (this) {
    .phone => const [(top: 150, height: 64), (top: 240, height: 40)],
    .tablet => const [],
  };

  /// How far a button stands out from the right side.
  double get buttonDepth => switch (this) {
    .phone => 2.5,
    .tablet => 0,
  };

  Size bodySizeAround(Size screenSize) =>
      Size(screenSize.width + 2 * bezel, screenSize.height + 2 * bezel);
}

const _frontColor = Color(0xFF17191C);
const _rimColor = Color(0xFF2B2E33);
const _sideColor = Color(0xFF3A3E44);
const _buttonColor = Color(0xFF474B52);
const _cameraColor = Color(0xFF050506);
const _screenOffColor = Color(0xFF0B0C0E);

@Preview(
  group: 'DeviceFrame',
  name: 'Phone, turned left',
  wrapper: onWideWindow,
)
Widget phoneTurnedLeftFramePreview() => DeviceFrame(
  device: .phone,
  pose: .turnedLeft,
  screenSize: DeviceKind.phone.screenSize,
  screen: const LoyaltyScreen(hasBeenSeen: true),
);

@Preview(
  group: 'DeviceFrame',
  name: 'Phone, turned right',
  wrapper: onWideWindow,
)
Widget phoneTurnedRightFramePreview() => DeviceFrame(
  device: .phone,
  pose: .turnedRight,
  screenSize: DeviceKind.phone.screenSize,
  screen: const LoyaltyScreen(hasBeenSeen: true),
);

@Preview(group: 'DeviceFrame', name: 'Phone', wrapper: onWideWindow)
Widget phoneFramePreview() => DeviceFrame(
  device: .phone,
  pose: .front,
  screenSize: DeviceKind.phone.screenSize,
  screen: const LoyaltyScreen(hasBeenSeen: true),
);

@Preview(group: 'DeviceFrame', name: 'Tablet', wrapper: onWideWindow)
Widget tabletFramePreview() => DeviceFrame(
  device: .tablet,
  pose: .front,
  screenSize: DeviceKind.tablet.screenSize,
  screen: const LauncherScreen(hasBeenSeen: true),
);
