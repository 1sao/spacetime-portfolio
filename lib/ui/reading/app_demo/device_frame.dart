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
  front(turn: 0, sideDepth: 0),

  /// Turned a little in perspective, so that its right side shows.
  turned(turn: 0.12, sideDepth: 5);

  const DevicePose({required this.turn, required this.sideDepth});

  /// The turn about the vertical axis, in radians. A positive turn shows
  /// the device's right side.
  final double turn;

  /// How much of the device's right side shows, in logical pixels of a
  /// [DeviceFrame] at its own size.
  final double sideDepth;

  /// How far the visitor's eye is from a [DeviceFrame] at its own size, in
  /// logical pixels.
  static const _eyeDistance = 1100.0;

  static DevicePose of(SectionLayout layout, DeviceKind device) =>
      switch ((layout, device)) {
        (.panel, .phone) => turned,
        _ => front,
      };

  /// Turns a device by [turn] and [lean] in perspective, or anything that
  /// lies in the device's plane. [scale] is the size that the caller draws
  /// at, over the [DeviceFrame]'s own size; it keeps the perspective the same
  /// at each size.
  Matrix4 transform({required double scale, required DeviceLean lean}) {
    assert(scale > 0);
    return Matrix4.identity()
      // Make far points smaller. Without this, a turn only makes the device
      // narrower.
      ..setEntry(3, 2, 1 / (_eyeDistance * scale))
      ..rotateY(turn + lean.turn)
      ..rotateX(lean.tilt);
  }
}

/// A small turn of a drawn device toward the mouse cursor, added to its
/// [DevicePose], in radians. [turn] is about the vertical axis: a positive turn
/// shows the device's right side. [tilt] is about the horizontal axis: a
/// positive tilt turns the screen down.
typedef DeviceLean = ({double turn, double tilt});

const DeviceLean noLean = (turn: 0, tilt: 0);

/// A drawn Android device in [pose] that shows [screen] at the device's
/// real screen size. Its size is [sizeOf].
class DeviceFrame extends StatelessWidget {
  const DeviceFrame({
    super.key,
    required this.device,
    required this.pose,
    required this.screen,
    this.lean = noLean,
  });

  final DeviceKind device;
  final DevicePose pose;
  final Widget screen;
  final DeviceLean lean;

  /// The size of the drawing in logical pixels: the device's front, the side
  /// that shows in [pose] and the buttons.
  static Size sizeOf(DeviceKind device, DevicePose pose) => Size(
    device.bodySize.width + pose.sideDepth + device.buttonDepth,
    device.bodySize.height,
  );

  @override
  Widget build(BuildContext context) {
    final body = device.bodySize;
    return SizedBox.fromSize(
      size: sizeOf(device, pose),
      // Draw the device in a layer of its own, then turn the layer. This is
      // faster, even with no turn (measured in Chrome).
      child: Transform(
        filterQuality: .medium,
        alignment: .center,
        transform: pose.transform(scale: 1, lean: lean),
        child: Stack(
          children: [
            if (pose.sideDepth > 0)
              Positioned(
                left: pose.sideDepth,
                top: 0,
                width: body.width,
                height: body.height,
                child: _Shape(color: _sideColor, radius: device.cornerRadius),
              ),
            for (final (:top, :height) in device.buttons)
              Positioned(
                right: 0,
                top: top,
                width: 2 * device.buttonDepth,
                height: height,
                child: _Shape(color: _buttonColor, radius: device.buttonDepth),
              ),
            Positioned(
              // Keep the demo's state, such as its scroll offsets, when the
              // pose changes the number of children.
              key: const ValueKey('front'),
              left: 0,
              top: 0,
              width: body.width,
              height: body.height,
              child: _Front(device: device, lean: lean, screen: screen),
            ),
          ],
        ),
      ),
    );
  }
}

class _Front extends StatelessWidget {
  const _Front({
    required this.device,
    required this.lean,
    required this.screen,
  });

  final DeviceKind device;
  final DeviceLean lean;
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
              child: DecoratedBox(
                position: .foreground,
                decoration: BoxDecoration(gradient: lean.sheen),
                child: RepaintBoundary(
                  child: AndroidScreen(size: device.screenSize, child: screen),
                ),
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

extension on DeviceLean {
  /// A faint reflection on the screen's glass. It slides across the screen
  /// as the device leans.
  Gradient get sheen {
    final slide = Alignment(-turn, tilt) * _sheenSlidePerRadian;
    return LinearGradient(
      begin: Alignment.topLeft + slide,
      end: Alignment.bottomRight + slide,
      colors: const [Color(0x12FFFFFF), Color(0x04FFFFFF), Color(0x00FFFFFF)],
      stops: const [0, 0.45, 1],
    );
  }
}

/// How far the sheen slides for each radian of lean. 1 is half of the
/// screen's width or height.
const _sheenSlidePerRadian = 6.0;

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
