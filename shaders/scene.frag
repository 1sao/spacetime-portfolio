#version 460 core
#include <flutter/runtime_effect.glsl>

// The scene: the hole with its disk, and up to four bodies, over the sky
// (sky.glsl). Each body is drawn in its own kind of look: a sphere of one
// color, a banded planet with or without rings (planet_ringed.glsl), or an
// Earth-like planet (planet_kepler.glsl).
//
// A fragment shader runs once for every pixel and returns that pixel's color.
// This one casts a ray from the camera through the pixel. The ray is a chain of
// straight pieces. A ray that enters the hole's lensing sphere has one piece to
// the sphere, short ones along the bent path inside it (from the path table in
// hole.glsl), and one after it; any other ray is one piece. Along the way it
// gathers the hole's light (its disk, its jets and the glow around its shadow)
// and finds the first two bodies it meets. It shades them over the sky where
// they let it through. Two, so that a body shows through the rings and soft
// edges of the body in front of it.
//
// lib/scene/render/scene_shader.dart sets the uniforms by name. Positions and
// lengths are in world units. Colors are red, green and blue, where 1 is
// full brightness; light can go above 1.

// For a soft scene, which is drawn smaller and scaled up (SceneSoftness in
// lib/scene/softness.dart): its size as a fraction of the window's, and the
// border around it, in its own pixels. The border is out of the window.
uniform float uScale;
uniform float uBorder;
// The hole: the radius of its shadow, of the sphere it bends rays in, and
// of the disk's outer edge. The disk turns by uDiskAngle.
uniform float uHoleShadowRadius;
uniform float uLensingRadius;
uniform float uDiskOuter;
uniform float uDiskAngle;
// 1 draws every body as a sphere of one color, the first element of its
// look, the hole's shadow in uPlaceholderHole, and black in place of the
// sky and the disk. 0 draws the scene.
uniform float uPlaceholders;
uniform vec3 uPlaceholderHole;

// The textures are set by position, in the order in which these files declare
// their samplers.
#include "include/sky.glsl"
#include "include/hole.glsl"
#include "include/camera.glsl"
#include "include/sphere.glsl"
#include "include/body_light.glsl"
#include "include/planet_ringed.glsl"
#include "include/planet_kepler.glsl"
#include "include/bodies.glsl"
#include "include/find_bodies.glsl"
#include "include/shade_body.glsl"
#include "include/hole_light.glsl"
#include "include/ray_pieces.glsl"
#include "include/cached_sky.glsl"

// The shader's output: this pixel's color, which main() sets. Red, green,
// blue and alpha (opacity), each from 0 to 1.
out vec4 fragColor;

// Follows the ray from the camera along direction past the hole. Adds the
// bodies it meets to front and back, and the hole's light to emission. Sets
// skyDirection to where the ray ends, and returns how much of the sky
// shows there: 0 if the hole catches the ray.
float traceRay(
  vec3 direction,
  inout Hit front,
  inout Hit back,
  inout LayeredLight emission,
  out vec3 skyDirection
) {
  float unit = holeUnit(uDiskOuter);
  float sphere = uLensingRadius / unit;
  skyDirection = direction;

  // The straight ray's nearest point to the hole, and its distance b.
  float along = -dot(uCamera, direction);
  vec3 nearest = uCamera + along * direction;
  float b = length(nearest);
  bool isCaught = along > 0.0 && b < uHoleShadowRadius;
  bool isBent = along > 0.0 && b < uLensingRadius &&
    dot(uCamera, uCamera) > uLensingRadius * uLensingRadius;
  if (!isBent) {
    float len = isCaught
      ? along - sqrt(uHoleShadowRadius * uHoleShadowRadius - b * b)
      : noHit;
    straightPiece(uCamera, direction, len, unit, sphere, front, back,
      emission);
    return isCaught ? 0.0 : 1.0;
  }

  // To the lensing sphere.
  float entry = along - sqrt(uLensingRadius * uLensingRadius - b * b);
  straightPiece(uCamera, direction, entry, unit, sphere,
    front, back, emission);

  // Inside it, along the path. The hole pulls the ray only toward itself,
  // so the path stays in the plane through the hole and the straight ray.
  // Only the bodies in the lensing radius and near that plane can meet it.
  vec3 across = b > 1e-6 ? nearest / b : uUp;
  vec3 normal = cross(direction, across);
  vec4 reach = uBodiesInLensingRadius;
  bvec4 candidates = bvec4(
    reach.x > 0.0 && abs(dot(uBody0.xyz, normal)) < reach.x,
    reach.y > 0.0 && abs(dot(uBody1.xyz, normal)) < reach.y,
    reach.z > 0.0 && abs(dot(uBody2.xyz, normal)) < reach.z,
    reach.w > 0.0 && abs(dot(uBody3.xyz, normal)) < reach.w
  );
  float share = b / uLensingRadius;
  vec3 point = (uCamera + direction * entry) / unit;
  for (int k = 0; k < pathPoints; k++) {
    vec2 xy = (vec2(
      pathValue(share, float(k)),
      pathValue(share, float(k + pathPoints))
    ) * 2.0 - 1.0) * sphere;
    vec3 next = xy.x * direction + xy.y * across;
    // The points after the path's end are all its last point.
    if (distance(next, point) < 1e-4) break;
    bentPiece(point, next, unit, sphere, candidates, front, back, emission);
    point = next;
  }
  if (isCaught) return 0.0;

  // Out of the sphere, turned toward the hole.
  float turn = pathValue(share, turnRow) * turnLimit;
  skyDirection = cos(turn) * direction - sin(turn) * across;
  if (uPlaceholders < 0.5) {
    addLight(uGlowColor * pathValue(share, glowRow) * glowLimit,
      layerBehind(front, back), emission);
  }
  straightPiece(point * unit, skyDirection, noHit, unit, sphere,
    front, back, emission);
  return 1.0;
}

void main() {
  vec2 pixel = (FlutterFragCoord().xy - uBorder) / uScale;
  vec3 direction = rayThrough(pixel);
  Hit front = noBody();
  Hit back = noBody();
  LayeredLight emission = LayeredLight(vec3(0.0), vec3(0.0), vec3(0.0));
  vec3 skyDirection;
  float skyShare = traceRay(
    direction,
    front,
    back,
    emission,
    skyDirection
  );

  // Each layer's light is the difference that it makes to the graded total.
  // If the layers were graded one by one, the edges of transparent parts, such
  // as a planet's glow, would show.
  vec3 sky;
  LayeredLight light = LayeredLight(vec3(0.0), vec3(0.0), vec3(0.0));
  if (uPlaceholders > 0.5) {
    sky = skyShare > 0.0 ? vec3(0.0) : uPlaceholderHole;
  } else {
    sky = cachedSky(skyDirection) * skyShare;
    light.front = grade(emission.front);
    if (front.slot >= 0) {
      vec3 toBack = grade(emission.front + emission.middle);
      light.middle = toBack - light.front;
      light.back =
        grade(emission.front + emission.middle + emission.back) - toBack;
    }
  }

  // The front body, then the back one where the front lets it show. The
  // back body hides a ringed planet behind its rings. One call of
  // shadeBody, so the shading is compiled once.
  vec4 c = vec4(light.front, 0.0);
  for (int layer = 0; layer < 2; layer++) {
    Hit hit = layer == 0 ? front : back;
    if (c.a >= 1.0) break;
    if (hit.slot >= 0) {
      c += shadeBody(
        hit.slot,
        pixel,
        hit.origin,
        hit.direction,
        layer == 0 && back.slot >= 0 ? length(back.point - front.origin) : noHit
      ) * (1.0 - c.a);
    }
    c.rgb += (layer == 0 ? light.middle : light.back) * (1.0 - c.a);
  }
  fragColor = vec4(c.rgb + sky * (1.0 - c.a), 1.0);
}
