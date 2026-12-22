// How the hole stretches the sky on the screen. Needs hole.glsl, camera.glsl
// and panorama.glsl.

// The least area of the sky, in art pixels, that a pixel counts as showing.
const float minAreaShrink = 1e-6;

// The sky's directions that a pixel shows, and the pixels to its right and
// below, after the hole bends their rays.
struct SkyDirections {
  vec3 here;
  vec3 right;
  vec3 down;
};

// The offset in art pixels from from to to, on the panorama with no hole.
//
// Measure on the panorama, because it stretches the sky sideways away from
// its horizon. Measured in the camera's view, the stars would stretch too.
// Past a pole, the offset is upside down, and SkyStretch turns it back.
vec2 panoramaArtPixelsBetween(vec3 from, vec3 to) {
  vec2 angleOffset = panoramaAnglesOf(to) - panoramaAnglesOf(from);
  angleOffset.x = mod(angleOffset.x + holePi, 2.0 * holePi) - holePi;
  return withRoll(angleOffset * uFocalLength) * uScale;
}

// How the hole stretches the sky around a pixel.
struct SkyStretch {
  // From the sky's art pixels to the screen's.
  mat2 screenFromSky;
  // How much larger the hole makes the sky here, by area.
  float areaGrowth;
};

float determinantOf(mat2 m) {
  return m[0][0] * m[1][1] - m[1][0] * m[0][1];
}

// The inverse of m, where a determinant nearer 0 than minDeterminant counts as
// minDeterminant.
mat2 inverseOf(mat2 m, float minDeterminant) {
  float determinant = determinantOf(m);
  return mat2(m[1][1], -m[0][1], -m[1][0], m[0][0]) /
    (sign(determinant) * max(abs(determinant), minDeterminant));
}

SkyStretch skyStretchAt(SkyDirections directions) {
  // How far the sky moves, in art pixels, for one pixel right and one down.
  mat2 skyFromScreen = mat2(
    panoramaArtPixelsBetween(directions.here, directions.right),
    panoramaArtPixelsBetween(directions.here, directions.down)
  );
  float areaShrink = max(abs(determinantOf(skyFromScreen)), minAreaShrink);
  return SkyStretch(
    inverseOf(skyFromScreen, minAreaShrink),
    1.0 / areaShrink
  );
}
