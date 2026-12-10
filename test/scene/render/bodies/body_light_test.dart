import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/render/bodies/body_light.dart';
import 'package:spacetime_portfolio/scene/render/looks.dart';
import 'package:vector_math/vector_math_64.dart';

import '../../../matchers.dart';

void main() {
  const lighting = Lighting();
  final bodyCenter = Vector3(3, -2, 10);

  final toHole = -bodyCenter.normalized();

  /// The direction from the body to a camera at [phase]. [around], in rad,
  /// turns the camera around the line from the hole to the body.
  Vector3 toCameraAt(double phase, {double around = 0}) {
    final across = toHole.cross(Vector3(0, 1, 0)).normalized();
    final side =
        across * math.cos(around) + toHole.cross(across) * math.sin(around);
    return toHole * math.cos(phase) + side * math.sin(phase);
  }

  BodyLight lightAt(double phase, {double around = 0}) => BodyLight.of(
    bodyCenter,
    cameraPosition: bodyCenter + toCameraAt(phase, around: around) * 8,
    lighting: lighting,
  );

  test('a body with the hole to its side is lit from the hole alone', () {
    for (
      var phase = 0.0;
      phase < lighting.mainLightAngles.start;
      phase += 0.1
    ) {
      final light = lightAt(phase);
      expect(light.mainLightPosition.length, nearlyEquals(0));
      expect(light.mainLightStrength, nearlyEquals(1));
      expect(light.nightSideReach, nearlyEquals(0));
      expect(light.fillLightStrength, nearlyEquals(0));
    }
  });

  test('the main light of a body in front of the hole comes from the camera '
      "side, from the hole's side and from as far away as the hole is", () {
    for (final phase in [1.6, 2.0, 2.4, 2.8, 3.1]) {
      final toMainLight = lightAt(phase).mainLightPosition - bodyCenter;
      final toCamera = toCameraAt(phase);
      expect(
        toMainLight.angleTo(toCamera),
        inInclusiveRange(
          lighting.mainLightAngles.start,
          lighting.mainLightAngles.end,
        ),
      );
      // The turn is in the plane of the hole and the camera.
      expect(
        toMainLight.angleTo(toHole),
        nearlyEquals(phase - toMainLight.angleTo(toCamera)),
      );
      expect(toMainLight.length, nearlyEquals(bodyCenter.length));
    }
  });

  test('a body in front of the hole has a main light that reaches '
      'onto the night side, and a fill light, which is strongest where the '
      'main light is out', () {
    final backlit = lightAt(lighting.backlitPhases.end);
    expect(backlit.nightSideReach, nearlyEquals(lighting.maxNightSideReach));
    expect(backlit.mainLightStrength, nearlyEquals(1));
    expect(
      backlit.fillLightStrength,
      nearlyEquals(lighting.backlitFillLightStrength),
    );

    final eclipsed = lightAt(math.pi);
    expect(eclipsed.mainLightStrength, nearlyEquals(0));
    expect(
      eclipsed.fillLightStrength,
      nearlyEquals(lighting.eclipseFillLightStrength),
    );
  });

  test('the light does not jump as the hole passes exactly behind a body', () {
    // The camera goes once around the body.
    const step = 0.001;
    final lights = [
      for (var phase = step; phase < math.pi; phase += step) lightAt(phase),
      lightAt(math.pi),
      for (var phase = math.pi - step; phase > step; phase -= step)
        lightAt(phase, around: math.pi),
    ];
    Vector3 mainLight(BodyLight light) =>
        (light.mainLightPosition - bodyCenter).normalized() *
        light.mainLightStrength;
    for (var i = 1; i < lights.length; i++) {
      final (light, last) = (lights[i], lights[i - 1]);
      expect(mainLight(light).distanceTo(mainLight(last)), lessThan(0.01));
      expect(light.nightSideReach, closeTo(last.nightSideReach, 0.01));
      expect(light.fillLightStrength, closeTo(last.fillLightStrength, 0.01));
    }
  });
}
