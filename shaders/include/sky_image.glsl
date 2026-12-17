// Reads the sky image. Each pixel holds sqrt(light / 2), which keeps more of
// the dim light in 8 bits.

uniform sampler2D uSkyImage;

// The sky in direction, blended between the four nearest directions of the
// lattice (see latticePlace in sky_lattice.glsl) by the texture's own
// filtering. Clamped half a cell inside the face, so no read crosses a face's
// edge.
vec3 skyImageAt(vec3 direction) {
  int face;
  vec2 place = clamp(
    latticePlace(direction, face),
    0.5,
    uSkyCells - 0.5
  );
  float faceIndex = float(face);
  vec2 corner = vec2(mod(faceIndex, 3.0), floor(faceIndex / 3.0)) * uSkyCells;
  vec3 stored =
    texture(uSkyImage, (corner + place) / (uSkyCells * vec2(3.0, 2.0))).rgb;
  return stored * stored * 2.0;
}
