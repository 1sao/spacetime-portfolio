#version 460 core
#include <flutter/runtime_effect.glsl>

// The hole over the sky, without bodies.

#include "include/hole.glsl"
#include "include/camera.glsl"
#include "include/sphere.glsl"
#include "include/hole_light.glsl"
#include "include/hole_path.glsl"
#include "include/hole_pass.glsl"
#include "include/sky/panorama.glsl"
#include "include/sky/cube_face.glsl"
#include "include/sky/sky_image.glsl"
#include "include/pixel_art.glsl"

// The least light of the hole, from 0 to 1 in its brightest channel, that
// hides the sky. Fainter light leaves the sky as it is.
const float minCoveringLight = 0.22;
// The least light of the gas over the shadow, from 0 to 1 in its brightest
// channel, that is lifted. Fainter gas stays as it is.
const float minLiftedGasLight = 0.03;
// The power that the light of lifted gas rises to. Below 1, faint gas rises
// most, and the tones keep their order.
const float gasLiftExponent = 0.6;

out vec4 fragColor;

// color with more saturation: farther from a gray of its brightest channel. A
// faint color gets up to twice its saturation, and a color at 1 keeps it.
vec3 moreSaturation(vec3 color) {
  float brightest = max(color.r, max(color.g, color.b));
  return max(mix(vec3(brightest), color, 2.0 - brightest), 0.0);
}

void main() {
  vec2 pixel = pixelAt(FlutterFragCoord().xy);
  HolePass pass = passHole(rayThrough(pixel));
  float unit = holeUnit(uDiskOuter);
  float sphere = uLensingRadius / unit;
  // A hard caught-or-not test gives a jagged rim. A pixel within half an art
  // pixel of the edge mixes the two colors of the ray at the edge.
  float along = -dot(uCamera, pass.direction);
  float edgeShare = uHoleShadowRadius / uLensingRadius;
  float sharePerPixel = along / (uFocalLength * uScale * uLensingRadius);
  float shadowCoverage = along > 0.0
    ? clamp(0.5 - (pass.share - edgeShare) / sharePerPixel, 0.0, 1.0)
    : 0.0;
  if (shadowCoverage < 1.0) pass.share = max(pass.share, edgeShare);
  // light is what every ray gathers. notCaughtLight is what a ray that is not
  // caught adds to it.
  vec3 light = vec3(0.0);
  vec3 notCaughtLight = vec3(0.0);
  vec3 start = uCamera;
  vec3 direction = pass.direction;
  float len = pass.len;
  // The same pieces of the ray as in lightBefore (body_layer.glsl).
  for (int piece = 0; piece < 2; piece++) {
    vec3 straight = straightLight(start, direction, len, unit, sphere);
    if (piece == 0) {
      light += straight;
    } else {
      notCaughtLight += straight;
    }
    if (piece == 1 || !pass.isBent) break;

    vec3 point = (start + direction * len) / unit;
    for (int k = 0; k < pathPoints; k++) {
      vec3 next = pathPoint(pass, k, sphere);
      if (distance(next, point) < 1e-4) break;
      light += lightAlong(point, next, sphere);
      point = next;
    }
    if (shadowCoverage >= 1.0) break;

    notCaughtLight += flowingGlow(
      glowAlong(pass),
      pass.across,
      pass.direction,
      pass.share,
      edgeShare
    );
    start = point * unit;
    direction = directionAfter(pass);
    len = noHit;
  }
  // Each color is limited to 1 before the mix, because the glow at the edge
  // is many times brighter than the screen can show.
  vec3 caught = min(grade(light), 1.0);
  // Lift faint gas over the shadow, because the disk's light grows with the
  // length of the ray in it: seen from above, the disk in front looks clear.
  float caughtBrightest = max(caught.r, max(caught.g, caught.b));
  if (caughtBrightest > minLiftedGasLight) {
    caught = moreSaturation(
      caught * pow(caughtBrightest, gasLiftExponent) / caughtBrightest
    );
  }
  vec3 notCaughtGraded = grade(light + notCaughtLight);
  // Draw the hole's bright light in place of the sky, not added to it, so
  // that the hole shows as an object in front of the sky.
  float brightest =
    max(notCaughtGraded.r, max(notCaughtGraded.g, notCaughtGraded.b));
  float covers = step(minCoveringLight, brightest);
  // Read the sky through the stars' panorama, so that the nebula keeps its
  // place against the stars.
  vec3 sky = skyImageAt(skyAfterHole(skyBeforeHole(pixel), pass));
  // Give the hole's light more hue. Without this, faint gas is nearly gray,
  // and takes the art colors of a gray sky.
  vec3 notCaught = min(mix(sky, moreSaturation(notCaughtGraded), covers), 1.0);
  // Only the shadow and bright gas hide the stars. Elsewhere, this layer adds
  // its light to them.
  float hidesStars = max(shadowCoverage, covers);
  fragColor = vec4(
    pixelArtColor(mix(notCaught, caught, shadowCoverage)),
    hidesStars
  );
}
