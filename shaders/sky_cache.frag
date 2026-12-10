#version 460 core
#include <flutter/runtime_effect.glsl>
#include "include/sky.glsl"

// The sky baked on the lattice of uSkyCells cells on each face of the cube
// (see latticePlace in sky.glsl), by lib/scene/render/sky/sky_cache.dart. The
// faces are in 3 columns and 2 rows, one pixel for each cell, which holds
// sqrt(color / 2): the square root keeps more of the dim colors in 8
// bits.

out vec4 fragColor;

void main() {
  vec2 pixel = floor(FlutterFragCoord().xy);
  // The half pixel keeps the division from falling just under a whole
  // number at a face's first pixel.
  vec2 faceCell = floor((pixel + 0.5) / uSkyCells);
  int face = int(faceCell.x + 3.0 * faceCell.y);
  vec2 place = pixel - faceCell * uSkyCells + 0.5;
  vec3 color = starNest(skyOrigin, latticeDirection(face, place));
  fragColor = vec4(sqrt(clamp(color * 0.5, 0.0, 1.0)), 1.0);
}
