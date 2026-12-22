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
#include "include/sky/sky_stretch.glsl"
#include "include/sky/pixel_stars.glsl"

out vec4 fragColor;

// The sky's direction at fragCoord, after the hole bends the ray there.
vec3 bentSkyDirectionAt(vec2 fragCoord) {
  vec2 pixel = pixelAt(fragCoord);
  return bentByHole(panoramaDirectionAt(pixel), passHole(rayThrough(pixel)));
}

SkyDirections skyDirectionsAt(vec2 fragCoord) {
  vec2 right = fragCoord + vec2(1.0, 0.0);
  vec2 down = fragCoord + vec2(0.0, 1.0);
  vec2 pixel = pixelAt(fragCoord);
  HolePass pass = passHole(rayThrough(pixel));
  vec3 here = panoramaDirectionAt(pixel);
  // If the hole does not bend this ray, skip passHole for the two next to it.
  // One of them may be bent, but only slightly, because the bend starts from
  // nothing.
  if (!pass.isBent) {
    return SkyDirections(
      here,
      panoramaDirectionAt(pixelAt(right)),
      panoramaDirectionAt(pixelAt(down))
    );
  }
  return SkyDirections(
    bentByHole(here, pass),
    bentSkyDirectionAt(right),
    bentSkyDirectionAt(down)
  );
}

void main() {
  SkyDirections directions = skyDirectionsAt(FlutterFragCoord().xy);
  vec2 densityAndWarmth = skyDensityAndWarmthAt(directions.here);
  float tone =
    skyStarTone(directions, skyStretchAt(directions), densityAndWarmth.x);
  vec3 nebula = nebulaColorOf(densityAndWarmth);
  vec3 star = tone == noStar ? vec3(0.0) : starColorOf(tone);
  // Add the star's light to the nebula's, so that a star in a bright cloud
  // still stands out.
  fragColor = vec4(min(nebula + star, 1.0), 1.0);
}
