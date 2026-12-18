// The path table (hole.glsl), from hole_textures.frag, and the color of the
// glow that a ray gathers in the lensing sphere.

uniform vec3 uGlowColor;
uniform sampler2D uPath;

// A value of the path table at impact parameter share, b over the lensing
// sphere's radius, from 0 to 1.
float pathValue(float share, float row) {
  vec4 texel = texture(uPath, vec2(share, (row + 0.5) / pathRows));
  return texel.r + (texel.g - 0.5) / 255.0;
}
