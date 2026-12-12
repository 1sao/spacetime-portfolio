import 'package:flutter/widget_previews.dart';
import 'package:material_ui/material_ui.dart';

import '../../../demos/android/android_screen.dart';
import '../../../demos/device_kind.dart';
import '../../../demos/loyalty/loyalty_screen.dart';
import '../../../viewport/window_size.dart';
import '../../previews.dart';

/// How a drawn device faces the visitor.
enum DevicePose {
  /// Straight at the visitor.
  front(turn: 0),

  /// Turned a little in perspective, so that its right side shows.
  turned(turn: 0.12);

  const DevicePose({required this.turn});

  /// The turn about the vertical axis, in radians. A positive turn shows
  /// the device's right side.
  final double turn;

  /// How far the visitor's eye is from a [DeviceFrame] at its own size, in
  /// logical pixels.
  static const _eyeDistance = 1100.0;

  static DevicePose of(SectionLayout layout, DeviceKind device) =>
      switch ((layout, device)) {
        (.panel, .phone) => turned,
        _ => front,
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

/// A drawn Android device in [pose] that shows [screen] at the device's
/// real screen size. Its size is [sizeOf].
class DeviceFrame extends StatelessWidget {
  const DeviceFrame({
    super.key,
    required this.device,
    required this.pose,
    required this.screen,
  });

  final DeviceKind device;
  final DevicePose pose;
  final Widget screen;

  /// The size of the drawing in logical pixels: the device's front, and in
  /// [DevicePose.turned] the side and the buttons that show.
  static Size sizeOf(DeviceKind device, DevicePose pose) => switch (pose) {
    .front => device.bodySize,
    .turned => Size(
      device.bodySize.width + _sideDepth + _buttonDepth,
      device.bodySize.height,
    ),
  };

  static const _sideDepth = 5.0;

  /// How far a side button stands out from the device's side.
  static const _buttonDepth = 1.5;

  @override
  Widget build(BuildContext context) {
    final front = _Front(device: device, screen: screen);
    final body = device.bodySize;
    return SizedBox.fromSize(
      size: sizeOf(device, pose),
      // Draw the device in a layer of its own, then turn the layer. This is
      // faster, even with no turn (measured in Chrome).
      child: Transform(
        filterQuality: .medium,
        alignment: .center,
        transform: pose.transform(scale: 1),
        child: switch (pose) {
          .front => front,
          .turned => Stack(
            children: [
              Positioned(
                left: _sideDepth,
                top: 0,
                width: body.width,
                height: body.height,
                child: _Shape(color: _sideColor, radius: device.cornerRadius),
              ),
              // Buttons on the device
              if (device == .phone)
                for (final (top, height) in const [
                  (150.0, 64.0),
                  (240.0, 40.0),
                ])
                  Positioned(
                    left: body.width + _sideDepth - _buttonDepth,
                    top: top,
                    width: 2 * _buttonDepth,
                    height: height,
                    child: const _Shape(
                      color: _buttonColor,
                      radius: _buttonDepth,
                    ),
                  ),
              Positioned(
                left: 0,
                top: 0,
                width: body.width,
                height: body.height,
                child: front,
              ),
            ],
          ),
        },
      ),
    );
  }
}

class _Front extends StatelessWidget {
  const _Front({required this.device, required this.screen});

  final DeviceKind device;
  final Widget screen;

  static const _cameraDiameter = 11.0;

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
          child: ClipRRect(
            borderRadius: .circular(device.cornerRadius - device.bezel),
            child: ColoredBox(
              color: _screenOffColor,
              child: RepaintBoundary(
                child: AndroidScreen(size: device.screenSize, child: screen),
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

  Size get bodySize =>
      Size(screenSize.width + 2 * bezel, screenSize.height + 2 * bezel);
}

const _frontColor = Color(0xFF17191C);
const _rimColor = Color(0xFF2B2E33);
const _sideColor = Color(0xFF3A3E44);
const _buttonColor = Color(0xFF474B52);
const _cameraColor = Color(0xFF050506);
const _screenOffColor = Color(0xFF0B0C0E);

@Preview(group: 'DeviceFrame', name: 'Phone, turned', wrapper: onWideWindow)
Widget turnedPhoneFramePreview() =>
    const DeviceFrame(device: .phone, pose: .turned, screen: LoyaltyScreen());

@Preview(group: 'DeviceFrame', name: 'Phone', wrapper: onWideWindow)
Widget phoneFramePreview() =>
    const DeviceFrame(device: .phone, pose: .front, screen: LoyaltyScreen());

@Preview(group: 'DeviceFrame', name: 'Tablet', wrapper: onWideWindow)
Widget tabletFramePreview() =>
    const DeviceFrame(device: .tablet, pose: .front, screen: SizedBox.shrink());
