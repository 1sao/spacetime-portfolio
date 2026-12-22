// The sky image: the nebula, on the faces of the cube around the camera in
// two rows of three. sky_textures.frag bakes it. Needs cube_face.glsl.

// The image's cells across a face. Each cell is one pixel and spans an equal
// angle.
uniform float uSkyCells;
// Each pixel holds the density in red and the warmth in green, both from 0
// to 1.
uniform sampler2D uSkyImage;
// The nebula's art colors: the cold ramp in the top row and the warm ramp in
// the bottom row, one pixel for each tone, from the empty sky to the lightest
// tone.
uniform sampler2D uSkyRamps;

// Equal to skyToneCount in lib/scene/pixel_art/sky/sky_look.dart.
const float skyToneCount = 5.0;
// The density where each tone starts, from tone 1 up. Tone 0 is the empty
// sky.
const vec4 skyToneStarts = vec4(0.12, 0.27, 0.42, 0.58);

// The density and the warmth in direction, each blended between the four
// nearest cells.
vec2 skyDensityAndWarmthAt(vec3 direction) {
  CubeFace face = cubeFaceFacing(direction);
  float cellsPerAngle = uSkyCells / quarterTurn;
  // Keep the read half a cell inside the face. Without this, it blends in
  // the next face in the image, which is not the next face on the sky.
  vec2 placeOnFace = clamp(
    anglesOf(face, direction) * cellsPerAngle + 0.5 * uSkyCells,
    0.5,
    uSkyCells - 0.5
  );
  vec2 faceCorner =
    vec2(mod(face.index, 3.0), floor(face.index / 3.0)) * uSkyCells;
  return texture(
    uSkyImage,
    (faceCorner + placeOnFace) / (uSkyCells * vec2(3.0, 2.0))
  ).rg;
}

// The nebula's art color for densityAndWarmth, as skyDensityAndWarmthAt
// reads them.
//
// Blend the density and the warmth, not the colors, so that the edge between
// two tones follows the clouds' shape, and every pixel still gets the color
// of one of the two tones.
vec3 nebulaColorOf(vec2 densityAndWarmth) {
  float tone = dot(step(skyToneStarts, vec4(densityAndWarmth.x)), vec4(1.0));
  float ramp = step(0.5, densityAndWarmth.y);
  return texture(
    uSkyRamps,
    (vec2(tone, ramp) + 0.5) / vec2(skyToneCount, 2.0)
  ).rgb;
}
