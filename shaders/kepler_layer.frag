#version 460 core
#include <flutter/runtime_effect.glsl>

// One body with the look of a Kepler planet, drawn over the hole and the sky
// (hole_layer.frag).

#include "include/hole.glsl"
#include "include/camera.glsl"
#include "include/sphere.glsl"
#include "include/bodies.glsl"
#include "include/body_light.glsl"
#include "include/planet_kepler.glsl"
#include "include/body_space.glsl"
#include "include/kepler_body.glsl"
#include "include/hole_light.glsl"
#include "include/hole_path.glsl"
#include "include/hole_pass.glsl"

float distanceToBody(vec3 origin, vec3 direction) {
  return distanceToKepler(origin, direction, uBody);
}

vec4 shadeBody(vec2 pixel, vec3 origin, vec3 direction) {
  return shadeKepler(drawnBody(), origin, direction);
}

#include "include/body_layer.glsl"
#include "include/pixel_art.glsl"

out vec4 fragColor;

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  fragColor =
    pixelArtLayerColor(bodyLayerColor(pixelAt(fragCoord)), floor(fragCoord));
}
