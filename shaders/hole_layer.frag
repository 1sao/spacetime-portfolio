#version 460 core
#include <flutter/runtime_effect.glsl>

// The hole over the sky, without bodies.

#include "include/sky_lattice.glsl"
#include "include/hole.glsl"
#include "include/camera.glsl"
#include "include/sphere.glsl"
#include "include/hole_light.glsl"
#include "include/hole_path.glsl"
#include "include/hole_pass.glsl"
#include "include/panorama.glsl"
#include "include/sky_image.glsl"
#include "include/pixel_art.glsl"

// The hole's light, from 0 to 1 in its brightest channel, from which it covers
// the sky with its own colors. Fainter light leaves the sky as it is.
const float minCoveringLight = 0.22;
// The light of the gas over the shadow, from 0 to 1 in its brightest channel,
// from which the gas is drawn as solid, as in the rest of a drawing.
const float faintestSolidGas = 0.03;
// The power that the light of solid gas rises to. Faint gas rises most, and
// the gas keeps the order of its tones.
const float solidGasExponent = 0.6;

out vec4 fragColor;

// color with more hue: farther from a gray of its brightest channel. A faint
// color gets up to twice its hue, and a color at 1 keeps it.
vec3 moreHue(vec3 color) {
  float brightest = max(color.r, max(color.g, color.b));
  return max(mix(vec3(brightest), color, 2.0 - brightest), 0.0);
}

void main() {
  vec2 pixel = pixelAt(FlutterFragCoord().xy);
  HolePass pass = passHole(rayThrough(pixel));
  float unit = holeUnit(uDiskOuter);
  float sphere = uLensingRadius / unit;
  // A hard caught-or-not test gives a jagged rim. A pixel within half a drawn
  // pixel of the edge mixes the two colors of the ray at the edge.
  float along = -dot(uCamera, pass.direction);
  float edgeShare = uHoleShadowRadius / uLensingRadius;
  float sharePerPixel = along / (uFocalLength * uPixelRatio * uLensingRadius);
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
  if (caughtBrightest > faintestSolidGas) {
    caught = moreHue(
      caught * pow(caughtBrightest, solidGasExponent) / caughtBrightest
    );
  }
  vec3 notCaughtGraded = grade(light + notCaughtLight);
  // The hole is an object in front of the sky, as in a drawing. Give drawn gas
  // more hue, because faint gas is nearly gray, and takes a gray sky's colors.
  float brightest =
    max(notCaughtGraded.r, max(notCaughtGraded.g, notCaughtGraded.b));
  float covers = step(minCoveringLight, brightest);
  // The sky under the stars lies on their panorama.
  vec3 sky = skyImageAt(skyAfterHole(skyBeforeHole(pixel), pass));
  vec3 notCaught = min(mix(sky, moreHue(notCaughtGraded), covers), 1.0);
  // Only the shadow and bright gas hide the stars. Elsewhere, this layer adds
  // its light to them.
  float hidesStars = max(shadowCoverage, covers);
  fragColor = vec4(
    pixelArtColor(mix(notCaught, caught, shadowCoverage)),
    hidesStars
  );
}
