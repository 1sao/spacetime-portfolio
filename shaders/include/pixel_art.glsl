// The colors of pixel art. PixelArtTable computes them ahead of time, because
// Direct3D takes long to compile a search for the nearest color, and each of
// the scene's shaders would have a copy of it.

// The art color of each color, for each pixel of the dither's tile: see
// PixelArtTable for the layout.
uniform sampler2D uArtTable;
// The art pixels across one tile of the dither.
uniform float uDitherSize;
// The art pixel where a tile starts.
uniform vec2 uDitherOrigin;
// How much of the look shows: 0 is the scene's own colors, 1 is all of it.
uniform float uArtStrength;
// The steps of a glow's light.
uniform float uGlowSteps;

// color, from 0 to 1, with the look at the art pixel artPixel.
vec3 pixelArtColor(vec3 color, vec2 artPixel) {
  vec3 steps = floor(sqrt(color) * 31.0 + 0.5);
  vec2 tilePixel = mod(artPixel - uDitherOrigin, uDitherSize);
  vec2 texel = steps.rg
    + 32.0 * vec2(steps.b, tilePixel.x + tilePixel.y * uDitherSize)
    + 0.5;
  vec2 tableSize = 32.0 * vec2(32.0, uDitherSize * uDitherSize);
  return mix(color, texture(uArtTable, texel / tableSize).rgb, uArtStrength);
}

// The same for a layer's premultiplied color and coverage. A glow has more
// light than coverage, so the brighter of the two brings the color to 0 to 1.
vec4 pixelArtLayerColor(vec4 color, vec2 artPixel) {
  float scale = max(max(color.r, color.g), max(color.b, max(color.a, 1e-4)));
  float glow = floor((scale - color.a) * uGlowSteps + 0.5) / uGlowSteps;
  return vec4(
    pixelArtColor(color.rgb / scale, artPixel) * (color.a + glow),
    color.a
  );
}
