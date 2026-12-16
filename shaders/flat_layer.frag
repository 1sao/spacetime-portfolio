#version 460 core
#include <flutter/runtime_effect.glsl>

// One body as a sphere of one color, the first element of its look, without
// light. It is drawn over the hole and the sky (hole_layer.frag). The tests
// find a body by its color.

#include "include/hole.glsl"
#include "include/camera.glsl"
#include "include/sphere.glsl"
#include "include/bodies.glsl"
// Only for its uniforms, which BodyUniforms sets for every look.
#include "include/body_light.glsl"
#include "include/hole_light.glsl"
#include "include/hole_path.glsl"
#include "include/hole_pass.glsl"

float distanceToBody(vec3 origin, vec3 direction) {
  return distanceToSphere(origin, direction, uBody);
}

vec4 shadeBody(vec2 pixel, vec3 origin, vec3 direction) {
  return vec4(uLook[0].rgb, 1.0);
}

#include "include/body_layer.glsl"
#include "include/pixel_art.glsl"

out vec4 fragColor;

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  fragColor =
    pixelArtLayerColor(bodyLayerColor(pixelAt(fragCoord)), floor(fragCoord));
}
