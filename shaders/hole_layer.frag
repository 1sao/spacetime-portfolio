#version 460 core
#include <flutter/runtime_effect.glsl>

// The hole over the sky, without bodies.

#include "include/sky.glsl"
#include "include/hole.glsl"
#include "include/camera.glsl"
#include "include/sphere.glsl"
#include "include/hole_light.glsl"
#include "include/hole_pass.glsl"
#include "include/cached_sky.glsl"
#include "include/pixel_art.glsl"

// 1 if stars are drawn under this layer, else 0.
uniform float uIsOverStars;

out vec4 fragColor;

void main() {
  HolePass pass = passHole(rayThrough(pixelAt(FlutterFragCoord().xy)));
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
      light += lightAlong(point, next, sphere, true);
      point = next;
    }
    if (shadowCoverage >= 1.0) break;

    notCaughtLight += glowAlong(pass);
    start = point * unit;
    direction = directionAfter(pass);
    len = noHit;
  }
  // Each color is limited to 1 before the mix, because the glow at the edge
  // is many times brighter than the screen can show.
  vec3 caught = min(grade(light), 1.0);
  vec3 notCaughtGraded = grade(light + notCaughtLight);
  vec3 notCaught = min(notCaughtGraded + cachedSky(direction), 1.0);
  // Only the shadow and bright gas hide the stars. Elsewhere, this layer adds
  // its light to them.
  float hidesStars = max(shadowCoverage, step(0.3, notCaughtGraded.r));
  fragColor = vec4(
    pixelArtColor(
      mix(notCaught, caught, shadowCoverage),
      floor(FlutterFragCoord().xy)
    ),
    mix(1.0, hidesStars, uIsOverStars)
  );
}
