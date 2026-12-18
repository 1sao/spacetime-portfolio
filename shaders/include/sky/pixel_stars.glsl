// Stars of a few squares each, at random places on the sky: at most one in
// each cell of a grid on each face of the cube around the camera. Needs
// hole.glsl, camera.glsl, panorama.glsl and cube_face.glsl.

// The cells across a face of the cube, for small, medium and large stars.
uniform vec3 uStarCells;
// The average chance that a cell has a star, for each size.
uniform vec3 uStarChances;
// The least angle from a cell's edge to its star, for each size, in
// radians.
uniform vec3 uStarMargins;
// How many twinkle steps have passed. Each star adds its own phase, so that
// the stars twinkle at different times.
uniform float uTwinkleStep;
// The shapes of medium and large stars (StarShapes), in tiles of
// 2 * shapeReach + 1 art pixels: red is the tone plus 1, over 4.
uniform sampler2D uStarShapes;

const float shapeReach = 9.0;
const float shapeTiles = 16.0;

const float noStar = -1.0;
const float smallStar = 0.0;
const float mediumStar = 1.0;
const float largeStar = 2.0;

// Where the hole makes the sky's area smaller than this share, its stars
// would crowd, so they are hidden, or dimmed by a tone.
const float hiddenBelowGrowth = 0.2;
const float dimmedBelowGrowth = 0.6;

// From dim to bright.
const vec3 starColor0 = vec3(0.290, 0.129, 0.322);
const vec3 starColor1 = vec3(0.690, 0.290, 0.549);
const vec3 starColor2 = vec3(0.949, 0.635, 0.769);
const vec3 starColor3 = vec3(1.0);

// Three random numbers from 0 to 1 for point. Points next to each other
// give numbers that are not alike.
vec3 starHash(vec3 point) {
  point = fract(point * vec3(0.1031, 0.1030, 0.0973));
  point += dot(point, point.yxz + 33.33);
  return fract((point.xxy + point.yxx) * point.zyx);
}

// The sky's directions that a pixel shows, and the pixels to its right and
// below, after the hole bends their rays.
struct SkyRays {
  vec3 here;
  vec3 right;
  vec3 down;
};

// The offset in art pixels from from to to, on the panorama with no hole.
//
// Measure on the panorama, not in the camera's view, because the panorama
// stretches the sky sideways away from its horizon. Measured in the camera's
// view, that stretch would stretch the stars too. Past a pole, where the
// panorama shows the sky upside down, the offset is upside down too, and
// SkyStretch turns it back.
vec2 panoramaArtPixelsBetween(vec3 from, vec3 to) {
  vec2 angleOffset = panoramaAnglesOf(to) - panoramaAnglesOf(from);
  angleOffset.x = mod(angleOffset.x + holePi, 2.0 * holePi) - holePi;
  return screenOffsetOf(angleOffset * uFocalLength) * uScale;
}

// How the hole stretches the sky around a pixel.
struct SkyStretch {
  // From the sky's art pixels to the screen's.
  mat2 screenFromSky;
  // How much larger the hole makes the sky here, by area.
  float areaGrowth;
};

SkyStretch skyStretchAt(SkyRays rays) {
  // How far the sky moves, in art pixels, for one pixel right and one down.
  mat2 skyFromScreen = mat2(
    panoramaArtPixelsBetween(rays.here, rays.right),
    panoramaArtPixelsBetween(rays.here, rays.down)
  );
  float determinant = skyFromScreen[0][0] * skyFromScreen[1][1] -
    skyFromScreen[1][0] * skyFromScreen[0][1];
  float areaShrink = max(abs(determinant), 1e-6);
  mat2 screenFromSky = mat2(
    skyFromScreen[1][1], -skyFromScreen[0][1],
    -skyFromScreen[1][0], skyFromScreen[0][0]
  ) / (sign(determinant) * areaShrink);
  return SkyStretch(screenFromSky, 1.0 / areaShrink);
}

// A star at a random place in a cell of the grid of its size.
struct Star {
  vec3 direction;
  // smallStar, mediumStar, largeStar, or noStar for no star.
  float size;
  // Random, from 0 to 1. Picks the bright small stars and the wide large
  // ones.
  float kind;
  // Random, a whole number from 0 to 996. Sets when the star twinkles.
  float phase;
};

// The grid of the stars of one size on each face.
struct StarGrid {
  // smallStar, mediumStar or largeStar.
  float size;
  float cells;
  // The average chance that a cell has a star.
  float chance;
  // The least angle from a cell's edge to its star, in radians.
  float margin;
};

// The star of grid in the cell at angles on face, or one of size noStar if
// the cell has none.
Star starInCell(StarGrid grid, CubeFace face, vec2 angles) {
  float cellAngle = quarterTurn / grid.cells;
  vec2 cell = floor(angles / cellAngle + 0.5 * grid.cells);
  vec3 hash = starHash(vec3(cell, face.index * 3.0 + grid.size) + 17.0);
  if (hash.x >= grid.chance) return Star(vec3(0.0), noStar, 0.0, 0.0);
  vec2 cellCorner = (cell - 0.5 * grid.cells) * cellAngle;
  vec2 starAngles = cellCorner + grid.margin +
    hash.yz * (cellAngle - 2.0 * grid.margin);
  vec3 moreRandom = starHash(hash * 1000.0);
  return Star(
    directionAt(face, starAngles),
    grid.size,
    moreRandom.x,
    floor(moreRandom.y * 997.0)
  );
}

vec2 nearestArtPixel(vec2 offset) {
  return floor(offset + 0.5);
}

// screen, shortened to no longer than sky.
vec2 neverLongerThan(vec2 screen, vec2 sky) {
  float screenLength = length(screen);
  return screenLength > 0.0
    ? screen * min(length(sky) / screenLength, 1.0)
    : screen;
}

// The whole art pixels from star's middle to the pixel that shows the sky
// in direction ray.
//
// Each square of a star gets one whole offset, so that a star keeps its shape
// wherever it is on the grid. Where the hole makes the sky larger, the star
// grows with it. Where the hole makes it smaller, the star keeps its size on
// the screen: thinner than an art pixel, most pixels would miss it.
vec2 artPixelsFromStar(Star star, vec3 ray, SkyStretch stretch) {
  vec2 sky = panoramaArtPixelsBetween(star.direction, ray);
  return nearestArtPixel(neverLongerThan(stretch.screenFromSky * sky, sky));
}

// 1 or 2 for a moment when the star is larger, -1 when it is smaller, and 0
// for most of the time.
float twinkleOf(Star star) {
  float stepInCycle =
    mod(uTwinkleStep + star.phase, star.size == smallStar ? 40.0 : 23.0);
  if (stepInCycle < 0.5 || abs(stepInCycle - 2.0) < 0.5) return 1.0;
  if (abs(stepInCycle - 1.0) < 0.5) {
    return star.size == smallStar ? 1.0 : 2.0;
  }
  if (abs(stepInCycle - 9.0) < 0.5 || abs(stepInCycle - 10.0) < 0.5) {
    return -1.0;
  }
  return 0.0;
}

// The tone, from 0 (dim) to 3 (bright), of star's square at offset from its
// middle, or noStar.
float toneAt(Star star, vec2 offset) {
  float twinkle = twinkleOf(star);
  float variant = mod(star.phase, 2.0) >= 1.0 ? 1.0 : 0.0;
  if (star.size == smallStar) {
    if (offset != vec2(0.0)) return noStar;
    // A third of the small stars are brighter than the others.
    float brightness = star.kind < 2.0 / 3.0 ? 0.0 : 1.0;
    return clamp(brightness + variant + twinkle, 0.0, 3.0);
  }
  if (max(abs(offset.x), abs(offset.y)) > shapeReach) return noStar;
  // A third of the large stars are wide.
  if (star.size == largeStar) variant = star.kind < 1.0 / 3.0 ? 1.0 : 0.0;
  float tile = (star.size - mediumStar) * 8.0 + variant * 4.0 + twinkle + 1.0;
  float tileWidth = 2.0 * shapeReach + 1.0;
  vec2 texel = vec2(
    tile * tileWidth + offset.x + shapeReach + 0.5,
    offset.y + shapeReach + 0.5
  );
  float stored =
    texture(uStarShapes, texel / vec2(shapeTiles, 1.0) / tileWidth).r;
  return floor(stored * 4.0 + 0.5) - 1.0;
}

// The tone of the stars that the pixel with rays shows, or noStar.
float skyStarTone(SkyRays rays, SkyStretch stretch) {
  if (stretch.areaGrowth < hiddenBelowGrowth) return noStar;
  CubeFace face = cubeFaceFacing(rays.here);
  vec2 angles = anglesOf(face, rays.here);
  float tone = noStar;
  // Test the three sizes in a loop. Written out three times, the test is
  // compiled three times by Direct3D, which makes the shader slower to load.
  for (int size = 0; size < 3; size++) {
    StarGrid grid = StarGrid(
      float(size),
      uStarCells[size],
      uStarChances[size],
      uStarMargins[size]
    );
    Star star = starInCell(grid, face, angles);
    if (star.size != noStar) {
      vec2 offset = artPixelsFromStar(star, rays.here, stretch);
      tone = max(tone, toneAt(star, offset));
    }
  }
  if (tone != noStar && stretch.areaGrowth < dimmedBelowGrowth) {
    tone = max(tone - 1.0, 0.0);
  }
  return tone;
}

// The color of a star's square with tone, which is from 0 (dim) to 3
// (bright).
vec3 starColorOf(float tone) {
  return tone < 0.5 ? starColor0
    : tone < 1.5 ? starColor1
    : tone < 2.5 ? starColor2
    : starColor3;
}
