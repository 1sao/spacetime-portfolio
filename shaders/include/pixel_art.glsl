// The colors of pixel art. PixelArtTable computes them ahead of time, because
// Direct3D takes long to compile a search for the nearest color, and each of
// the scene's shaders would have a copy of it.

// The art color of each color: see PixelArtTable for the layout.
uniform sampler2D uArtTable;
// The steps of light in a glow, so that a glow has a few flat tones.
const float glowSteps = 5.0;

// The art color of color, which is from 0 to 1 in each channel.
vec3 pixelArtColor(vec3 color) {
  vec3 steps = floor(sqrt(color) * 31.0 + 0.5);
  vec2 texel = steps.rg + vec2(32.0 * steps.b, 0.0) + 0.5;
  return texture(uArtTable, texel / vec2(32.0 * 32.0, 32.0)).rgb;
}

// The same for a layer's premultiplied color and coverage. A glow has more
// light than coverage, so the brighter of the two brings the color to 0 to 1.
vec4 pixelArtLayerColor(vec4 color) {
  float scale = max(max(color.r, color.g), max(color.b, max(color.a, 1e-4)));
  float glow = floor((scale - color.a) * glowSteps + 0.5) / glowSteps;
  return vec4(
    pixelArtColor(color.rgb / scale) * (color.a + glow),
    color.a
  );
}
