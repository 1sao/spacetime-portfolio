#version 460 core
#include <flutter/runtime_effect.glsl>

// The pixel-art stars, under the hole's layer. Where the hole's layer is
// see-through, they show; elsewhere it covers them.

#include "include/hole.glsl"
#include "include/camera.glsl"
#include "include/sphere.glsl"
#include "include/hole_path.glsl"
#include "include/hole_pass.glsl"
#include "include/panorama.glsl"
#include "include/pixel_stars.glsl"

out vec4 fragColor;

// The sky's direction at fragCoord, after the hole bends the ray there.
vec3 skyDirectionThrough(vec2 fragCoord) {
  vec2 pixel = pixelAt(fragCoord);
  return skyAfterHole(skyBeforeHole(pixel), passHole(rayThrough(pixel)));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 right = fragCoord + vec2(1.0, 0.0);
  vec2 down = fragCoord + vec2(0.0, 1.0);
  HolePass pass = passHole(rayThrough(pixelAt(fragCoord)));
  // Take the rays next to an unbent ray as unbent too, so they need no passes.
  vec3 ray = skyBeforeHole(pixelAt(fragCoord));
  vec3 rayRight = skyBeforeHole(pixelAt(right));
  vec3 rayDown = skyBeforeHole(pixelAt(down));
  if (pass.isBent) {
    ray = skyAfterHole(ray, pass);
    rayRight = skyDirectionThrough(right);
    rayDown = skyDirectionThrough(down);
  }
  SkyScale scale = skyScaleAt(ray, rayRight, rayDown);
  float tone = skyStarTone(ray, scale);
  fragColor = tone < 0.0 ? vec4(0.0) : vec4(starColorOf(tone), 1.0);
}
