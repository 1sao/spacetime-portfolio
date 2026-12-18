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

void main() {
  vec2 pixel = pixelAt(FlutterFragCoord().xy);
  vec3 ray = skyAfterHole(skyBeforeHole(pixel), passHole(rayThrough(pixel)));
  float tone = skyStarTone(ray);
  fragColor = tone < 0.0 ? vec4(0.0) : vec4(starColorOf(tone), 1.0);
}
