import '../../space/system/body.dart';
import '../../space/system/system.dart';

/// The bodies of the system, each with its camera nearer.
final closeUpBodies = {
  for (final MapEntry(key: section, value: body) in bodies.entries)
    section: Body(
      orbit: body.orbit,
      radius: body.radius,
      spinRate: body.spinRate,
      obliquity: body.obliquity,
      look: body.look,
      cameraDistanceInRadii: body.cameraDistanceInRadii * 0.72,
    ),
};
