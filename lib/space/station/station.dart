import 'package:vector_math/vector_math_64.dart';

import '../camera/aim.dart';
import '../camera/camera.dart';
import '../camera/camera_turn.dart';
import '../camera/direction_and_distance.dart';
import '../system/body.dart';
import '../system/system.dart';
import 'backdrop.dart';
import 'framing.dart';

/// A place on the scroll where the camera stays: what it looks at, and
/// from where.
sealed class Station {
  const Station._(this.framing);

  /// The Landing: the hole, seen from [viewpoint], or [lineUpViewpoint].
  factory Station.landing(Framing framing, {DirectionAndDistance? viewpoint}) =
      LandingStation._;

  /// [body], from where [backdrop] shows at its offset from the body.
  factory Station.body(
    Body body,
    Framing framing, {
    required Backdrop backdrop,
  }) = BodyStation._;

  /// The hole, from [viewpoint], or [holeViewpoint], turned to [sideOf]'s
  /// side, so the move in from [sideOf] goes nearly straight and keeps the
  /// hole in front.
  factory Station.hole(
    Framing framing, {
    required Station sideOf,
    DirectionAndDistance? viewpoint,
  }) = HoleStation._;

  final Framing framing;

  Camera cameraAt(double orbitTime, {double scrollOffset = 0});
}

final class LandingStation extends Station {
  LandingStation._(super.framing, {DirectionAndDistance? viewpoint})
    : viewpoint = viewpoint ?? lineUpViewpoint,
      super._();

  final DirectionAndDistance viewpoint;

  @override
  Camera cameraAt(double orbitTime, {double scrollOffset = 0}) =>
      framing.cameraAt(Vector3.zero(), viewpoint, scrollOffset: scrollOffset);
}

final class BodyStation extends Station {
  BodyStation._(this.body, super.framing, {required this.backdrop})
    : assert(framing.roll == 0, 'A body station does not roll.'),
      super._();

  final Body body;
  final Backdrop backdrop;

  @override
  Camera cameraAt(double orbitTime, {double scrollOffset = 0}) {
    final bodyPosition = body.positionAt(orbitTime);
    return framing
        .cameraAt(
          bodyPosition,
          levelViewpointShowing(
            backdrop.offsetFromBody,
            fromSecondPoint: bodyPosition - backdrop.positionAt(orbitTime),
            distance: body.radius * body.cameraDistanceInRadii,
          ),
          scrollOffset: scrollOffset,
        )
        .turnedAboutTarget(CameraTurn(azimuth: 0, elevation: body.cameraLift));
  }
}

final class HoleStation extends Station {
  HoleStation._(
    super.framing, {
    required this.sideOf,
    DirectionAndDistance? viewpoint,
  }) : viewpoint = viewpoint ?? holeViewpoint,
       super._();

  final Station sideOf;
  final DirectionAndDistance viewpoint;

  @override
  Camera cameraAt(double orbitTime, {double scrollOffset = 0}) {
    final sideAzimuth = DirectionAndDistance.of(
      sideOf.cameraAt(orbitTime).position,
    ).azimuth;
    return framing.cameraAt(
      Vector3.zero(),
      DirectionAndDistance(
        azimuth: sideAzimuth + viewpoint.azimuth,
        elevation: viewpoint.elevation,
        distance: viewpoint.distance,
      ),
      scrollOffset: scrollOffset,
    );
  }
}
