// Stars of a few squares each, at random places on the sky: at most one in
// each cell of a grid on each face of the cube around the camera. Denser
// clouds of the nebula have more stars. Needs hole.glsl, camera.glsl,
// panorama.glsl, cube_face.glsl, sky_hash.glsl and sky_image.glsl.

// The nebula's seed, which places the stars too.
uniform float uSkySeed;
// The cells across a face of the cube, for small, medium and large stars.
uniform vec3 uStarCells;
// For each size, the chance that a cell has a star in the empty sky, and in
// thick clouds. A cell's chance moves between the two with the nebula's
// density at its star.
uniform vec3 uStarEmptyChances;
uniform vec3 uStarDenseChances;
// The least angle from a cell's edge to its star, for each size, in
// radians. Large stars keep it only from their cell's left and right edges.
uniform vec3 uStarMargins;
// How many twinkle steps have passed. Each star adds its own phase, so that
// the stars twinkle at different times.
uniform float uTwinkleStep;
// The shapes of medium and large stars (StarShapes), in tiles of
// 2 * maxShapeReach + 1 art pixels. Red is 0 where there is no star, and 1/4,
// 2/4, 3/4 and 4/4 for tones 0 (dim) to 3 (bright).
uniform sampler2D uStarShapes;

const float maxShapeReach = 8.0;
// The tiles of one shape, one for each twinkle from minTwinkle to 2.
const float tilesPerShape = 4.0;
const float minTwinkle = -1.0;
// Medium stars have an even and an odd shape, and large stars a narrow and a
// wide one.
const float tilesPerSize = 2.0 * tilesPerShape;
const float shapeTiles = 2.0 * tilesPerSize;

// The steps from one twinkle of a star to its next.
const float smallTwinkleCycle = 40.0;
const float shapeTwinkleCycle = 23.0;

const float noStar = -1.0;
const float smallStar = 0.0;
const float mediumStar = 1.0;
const float largeStar = 2.0;

// Where the hole makes the sky's area smaller than this share, its stars
// would crowd, so they are hidden, or dimmed by a tone.
const float hiddenBelowGrowth = 0.2;
const float dimmedBelowGrowth = 0.6;

// The least area of the sky, in art pixels, that a pixel counts as showing.
const float minAreaShrink = 1e-6;

// The densities where a cell's chance starts to move from the empty sky's,
// and where it reaches the thick clouds'.
const float emptySkyDensity = 0.05;
const float denseCloudDensity = 0.6;

// From dim to bright.
const vec3 starColor0 = vec3(0.290, 0.129, 0.322);
const vec3 starColor1 = vec3(0.690, 0.290, 0.549);
const vec3 starColor2 = vec3(0.949, 0.635, 0.769);
const vec3 starColor3 = vec3(1.0);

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
  // The chance that a cell has a star in the empty sky and in thick clouds.
  float emptyChance;
  float denseChance;
  // The least angle from a cell's edge to its star, in radians.
  float margin;
};

// Whether a star at angles on a face is at least margin from the face's edges.
bool isInsideFace(vec2 angles, float margin) {
  float limit = 0.5 * quarterTurn - margin + 1e-5;
  return abs(angles.x) <= limit && abs(angles.y) <= limit;
}

// The star of grid in cell on face, or one of size noStar if the cell has
// none. The cell's row is shifted right by rowShift cells, and the star's
// middle keeps margin from the cell's left and right edges, and from its top
// and bottom ones. pixelDensity is the nebula's density at the pixel.
Star starAt(
  StarGrid grid,
  CubeFace face,
  vec2 cell,
  float rowShift,
  vec2 margin,
  float pixelDensity
) {
  Star none = Star(vec3(0.0), noStar, 0.0, 0.0);
  float cellAngle = quarterTurn / grid.cells;
  vec4 hash =
    hash44(vec4(cell, face.index * 3.0 + grid.size, uSkySeed) + 17.0);
  float chanceRoll = hash.x;
  vec2 placeInCell = hash.yz;
  float phaseRoll = hash.w;
  // Skip the density's read where no density gives a star. Direct3D may run
  // the read anyway.
  if (chanceRoll >= max(grid.emptyChance, grid.denseChance)) return none;
  vec2 cellCorner =
    (cell - vec2(rowShift, 0.0) - 0.5 * grid.cells) * cellAngle;
  vec2 starAngles =
    cellCorner + margin + placeInCell * (cellAngle - 2.0 * margin);
  // The pixels past the face's edge never check this cell, so a star that
  // reached over the edge would be cut.
  if (!isInsideFace(starAngles, grid.margin)) return none;
  vec3 direction = directionAt(face, starAngles);
  // Read the density at the star's middle, so that a cloud's edge never cuts
  // a star. A small star is a single pixel, so it needs no read of its own.
  float density = grid.size == smallStar
    ? pixelDensity
    : skyDensityAndWarmthAt(direction).x;
  float chance = mix(
    grid.emptyChance,
    grid.denseChance,
    smoothstep(emptySkyDensity, denseCloudDensity, density)
  );
  if (chanceRoll >= chance) return none;
  // Below chance, chanceRoll / chance is spread evenly from 0 to 1.
  float kind = chanceRoll / chance;
  return Star(direction, grid.size, kind, floor(phaseRoll * 997.0));
}

// The star of grid in the cell at angles on face, or one of size noStar if
// the cell has none. The star keeps its margin from all four edges of its
// cell, so that it never reaches past them.
Star starInCell(
  StarGrid grid,
  CubeFace face,
  vec2 angles,
  float pixelDensity
) {
  float cellAngle = quarterTurn / grid.cells;
  vec2 cell = floor(angles / cellAngle + 0.5 * grid.cells);
  return starAt(grid, face, cell, 0.0, vec2(grid.margin), pixelDensity);
}

// How far row of grid's cells on face is shifted right, in cells, from 0 to
// 1. Each seed shifts the rows in its own way.
float rowShiftOf(StarGrid grid, CubeFace face, float row) {
  return hash11(
    row + 256.0 * (face.index * 3.0 + grid.size) + 4608.0 * uSkySeed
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
// in direction.
//
// Each square of a star gets one whole offset, so that a star keeps its shape
// wherever it is on the grid. Where the hole makes the sky larger, the star
// grows with it. Where the hole makes it smaller, the star keeps its size on
// the screen: thinner than an art pixel, most pixels would miss it.
vec2 artPixelsFromStar(Star star, vec3 direction, SkyStretch stretch) {
  vec2 sky = panoramaArtPixelsBetween(star.direction, direction);
  return nearestArtPixel(neverLongerThan(stretch.screenFromSky * sky, sky));
}

bool isStep(float stepInCycle, float index) {
  return abs(stepInCycle - index) < 0.5;
}

// 1 or 2 for a moment when the star is larger, -1 when it is smaller, and 0
// for most of the time.
float twinkleOf(Star star) {
  bool isSmall = star.size == smallStar;
  float stepInCycle = mod(
    uTwinkleStep + star.phase,
    isSmall ? smallTwinkleCycle : shapeTwinkleCycle
  );
  if (isStep(stepInCycle, 0.0) || isStep(stepInCycle, 2.0)) return 1.0;
  if (isStep(stepInCycle, 1.0)) return isSmall ? 1.0 : 2.0;
  if (isStep(stepInCycle, 9.0) || isStep(stepInCycle, 10.0)) return -1.0;
  return 0.0;
}

bool hasOddPhase(Star star) {
  return mod(star.phase, 2.0) >= 1.0;
}

// The tone of a small star, a single square.
float smallStarTone(Star star, vec2 offset) {
  if (offset != vec2(0.0)) return noStar;
  // A third of the small stars are brighter than the others.
  float brightness = star.kind < 2.0 / 3.0 ? 0.0 : 1.0;
  if (hasOddPhase(star)) brightness += 1.0;
  return clamp(brightness + twinkleOf(star), 0.0, 3.0);
}

// The tone of a medium or large star, from its tile of uStarShapes.
float shapeTone(Star star, vec2 offset) {
  if (max(abs(offset.x), abs(offset.y)) > maxShapeReach) return noStar;
  // A third of the large stars are wide.
  bool hasSecondShape =
    star.size == largeStar ? star.kind < 1.0 / 3.0 : hasOddPhase(star);
  float tile = (star.size - mediumStar) * tilesPerSize +
    (hasSecondShape ? tilesPerShape : 0.0) +
    twinkleOf(star) - minTwinkle;
  float tileWidth = 2.0 * maxShapeReach + 1.0;
  vec2 texel = vec2(tile * tileWidth, 0.0) + offset + maxShapeReach + 0.5;
  float stored =
    texture(uStarShapes, texel / vec2(shapeTiles, 1.0) / tileWidth).r;
  return floor(stored * 4.0 + 0.5) - 1.0;
}

// The tone, from 0 (dim) to 3 (bright), of star's square at offset from its
// middle, or noStar.
float toneAt(Star star, vec2 offset) {
  if (star.size == smallStar) return smallStarTone(star, offset);
  return shapeTone(star, offset);
}

// The tone of grid's large stars that the pixel with directions shows, or
// noStar.
//
// Large stars are big next to their cells, so in thick clouds they would line
// up in rows and columns. To break the columns, each row is shifted by a random
// amount. To break the rows, a star's middle may be anywhere in its cell's
// height, so it can reach into the next row, and the pixel checks two rows.
float largeStarTone(
  StarGrid grid,
  CubeFace face,
  vec2 angles,
  SkyDirections directions,
  SkyStretch stretch,
  float pixelDensity
) {
  float cellAngle = quarterTurn / grid.cells;
  vec2 place = angles / cellAngle + 0.5 * grid.cells;
  float nearerRow = fract(place.y) < 0.5 ? -1.0 : 1.0;
  float tone = noStar;
  for (int i = 0; i < 2; i++) {
    float row = floor(place.y) + float(i) * nearerRow;
    float shift = rowShiftOf(grid, face, row);
    Star star = starAt(
      grid,
      face,
      vec2(floor(place.x + shift), row),
      shift,
      vec2(grid.margin, 0.0),
      pixelDensity
    );
    if (star.size != noStar) {
      vec2 offset = artPixelsFromStar(star, directions.here, stretch);
      tone = max(tone, toneAt(star, offset));
    }
  }
  return tone;
}

// The tone of the stars that the pixel with directions shows, or noStar.
// pixelDensity is the nebula's density at the pixel.
float skyStarTone(
  SkyDirections directions,
  SkyStretch stretch,
  float pixelDensity
) {
  if (stretch.areaGrowth < hiddenBelowGrowth) return noStar;
  CubeFace face = cubeFaceFacing(directions.here);
  vec2 angles = anglesOf(face, directions.here);
  float tone = noStar;
  // Test the three sizes in a loop. Written out three times, the test is
  // compiled three times by Direct3D, which makes the shader slower to load.
  for (int size = 0; size < 3; size++) {
    StarGrid grid = StarGrid(
      float(size),
      uStarCells[size],
      uStarEmptyChances[size],
      uStarDenseChances[size],
      uStarMargins[size]
    );
    if (size == 2) {
      tone = max(
        tone,
        largeStarTone(grid, face, angles, directions, stretch, pixelDensity)
      );
    } else {
      Star star = starInCell(grid, face, angles, pixelDensity);
      if (star.size != noStar) {
        vec2 offset = artPixelsFromStar(star, directions.here, stretch);
        tone = max(tone, toneAt(star, offset));
      }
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
