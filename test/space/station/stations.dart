import 'package:spacetime_portfolio/space/station/backdrop.dart';
import 'package:spacetime_portfolio/space/station/framing.dart';
import 'package:spacetime_portfolio/space/station/screen_point.dart';
import 'package:spacetime_portfolio/space/station/station.dart';
import 'package:spacetime_portfolio/space/system/body.dart';
import 'package:spacetime_portfolio/space/system/system.dart';
import 'package:vector_math/vector_math_64.dart';

final wideWindowBackdrop = Backdrop.hole(offsetFromBody: Vector2(-0.07, 0.2));

Station wideWindowBodyStation(Body body) => Station.body(
  body,
  Framing(
    screenPoint: ScreenPoint.fixed(Vector2(0.81, 0.7)),
    focalLength: 1400,
  ),
  backdrop: wideWindowBackdrop,
);

/// The site's stations, framed as on a wide window: the Landing, a body
/// station for each body with the hole behind it, then the hole.
List<Station> wideWindowStations() {
  final bodyStations = [
    for (final body in bodies.values) wideWindowBodyStation(body),
  ];
  return [
    Station.landing(
      Framing(
        screenPoint: ScreenPoint.fixed(Vector2(0.5, 0.32)),
        focalLength: 1400,
      ),
    ),
    ...bodyStations,
    Station.hole(
      Framing(
        screenPoint: ScreenPoint.fixed(Vector2(0.82, 0.5)),
        focalLength: 1400,
      ),
      sideOf: bodyStations.last,
    ),
  ];
}
