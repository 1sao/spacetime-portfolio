#version 460 core
#include <flutter/runtime_effect.glsl>

// The sky in pixel art: the nebula and the stars, under the hole's layer.
// Where the hole's layer is see-through, the sky shows; elsewhere it covers
// the sky.

#include "include/hole.glsl"
#include "include/camera.glsl"
#include "include/sphere.glsl"
#include "include/hole_path.glsl"
#include "include/hole_pass.glsl"
#include "include/sky/panorama.glsl"
#include "include/sky/cube_face.glsl"
#include "include/sky/sky_hash.glsl"
#include "include/sky/sky_image.glsl"
#include "include/sky/pixel_stars.glsl"

out vec4 fragColor;

// The sky's direction at fragCoord, after the hole bends the ray there.
vec3 skyThrough(vec2 fragCoord) {
  vec2 pixel = pixelAt(fragCoord);
  return skyAfterHole(skyBeforeHole(pixel), passHole(rayThrough(pixel)));
}

SkyRays skyRaysAt(vec2 fragCoord) {
  vec2 right = fragCoord + vec2(1.0, 0.0);
  vec2 down = fragCoord + vec2(0.0, 1.0);
  vec2 pixel = pixelAt(fragCoord);
  HolePass pass = passHole(rayThrough(pixel));
  vec3 here = skyBeforeHole(pixel);
  // Take the rays next to an unbent ray as unbent too, so they need no passes.
  if (!pass.isBent) {
    return SkyRays(
      here,
      skyBeforeHole(pixelAt(right)),
      skyBeforeHole(pixelAt(down))
    );
  }
  return SkyRays(skyAfterHole(here, pass), skyThrough(right), skyThrough(down));
}

void main() {
  SkyRays rays = skyRaysAt(FlutterFragCoord().xy);
  // Read the nebula on this layer's grid, so that it moves with the stars by
  // whole art pixels, and does not jitter.
  vec2 densityAndWarmth = skyDensityAndWarmthAt(rays.here);
  float tone = skyStarTone(rays, skyStretchAt(rays), densityAndWarmth.x);
  vec3 nebula = nebulaColorOf(densityAndWarmth);
  vec3 star = tone == noStar ? vec3(0.0) : starColorOf(tone);
  // Add the star's light to the nebula's, so that a star in a bright cloud
  // still stands out.
  fragColor = vec4(min(nebula + star, 1.0), 1.0);
}
