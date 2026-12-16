#version 460 core
#include <flutter/runtime_effect.glsl>

// The hole over the sky, without bodies.

#include "include/sky.glsl"
#include "include/hole.glsl"
#include "include/camera.glsl"
#include "include/sphere.glsl"
#include "include/hole_light.glsl"
#include "include/hole_path.glsl"
#include "include/hole_pass.glsl"
#include "include/panorama.glsl"
#include "include/cached_sky.glsl"
#include "include/pixel_art.glsl"

// 1 if stars are drawn under this layer, else 0. The sky under the stars lies
// on their panorama.
uniform float uIsOverStars;
// The light, in its brightest channel, from which the hole's light covers the
// sky. Fainter light leaves the sky as it is. 0 adds all light to the sky.
uniform float uCoveringLight;
// Over the shadow, the light of gas brighter than x, in its brightest channel,
// rises to its power y. A y of 0 leaves it as it is.
uniform vec2 uSolidGas;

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
  if (uSolidGas.y > 0.0 && caughtBrightest > uSolidGas.x) {
    caught = moreHue(
      caught * pow(caughtBrightest, uSolidGas.y) / caughtBrightest
    );
  }
  vec3 notCaughtGraded = grade(light + notCaughtLight);
  // With a covering light, the hole is an object in front of the sky, as in a
  // drawing. Without one, the gas's light and the sky's add up. Give drawn gas
  // more hue, because faint gas is nearly gray, and takes a gray sky's colors.
  float brightest =
    max(notCaughtGraded.r, max(notCaughtGraded.g, notCaughtGraded.b));
  float covers = uCoveringLight > 0.0 ? step(uCoveringLight, brightest) : 0.0;
  vec3 sky = cachedSky(
    uIsOverStars > 0.5 ? skyAfterHole(skyBeforeHole(pixel), pass) : direction
  );
  vec3 notCaught = min(
    uCoveringLight > 0.0
      ? mix(sky, moreHue(notCaughtGraded), covers)
      : notCaughtGraded + sky,
    1.0
  );
  // Only the shadow and bright gas hide the stars. Elsewhere, this layer adds
  // its light to them.
  float hidesStars = max(
    shadowCoverage,
    uCoveringLight > 0.0 ? covers : step(0.3, notCaughtGraded.r)
  );
  fragColor = vec4(
    pixelArtColor(
      mix(notCaught, caught, shadowCoverage),
      floor(FlutterFragCoord().xy)
    ),
    mix(1.0, hidesStars, uIsOverStars)
  );
}
