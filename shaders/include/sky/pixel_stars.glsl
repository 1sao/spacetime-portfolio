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
const float shapeTiles = 16.0;

const float noStar = -1.0;
const float smallStar = 0.0;
const float mediumStar = 1.0;
const float largeStar = 2.0;

// Where the hole makes the sky's area smaller than this share, its stars
// would crowd, so they are hidden, or dimmed by a tone.
const float hiddenBelowGrowth = 0.2;
const float dimmedBelowGrowth = 0.6;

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
  // The chance that a cell has a star in the empty sky and in thick clouds.
  float emptyChance;
  float denseChance;
  // The least angle from a cell's edge to its star, in radians.
  float margin;
};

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
  // Skip the density's read where no density gives a star. Direct3D may run
  // the read anyway.
  if (hash.x >= max(grid.emptyChance, grid.denseChance)) return none;
  vec2 cellCorner =
    (cell - vec2(rowShift, 0.0) - 0.5 * grid.cells) * cellAngle;
  vec2 starAngles = cellCorner + margin + hash.yz * (cellAngle - 2.0 * margin);
  // A shifted row's cells reach past the face's edges, and so do the stars
  // that may sit anywhere in their cell's height. Keep each star inside its
  // face, which the pixels across the edge never check.
  float faceLimit = 0.5 * quarterTurn - grid.margin + 1e-5;
  if (abs(starAngles.x) > faceLimit || abs(starAngles.y) > faceLimit) {
    return none;
  }
  vec3 direction = directionAt(face, starAngles);
  // Read the density at the star's middle, so that each pixel of the star
  // gets the same chance, and a cloud's edge never cuts a star. A small star
  // is a single pixel, and shows only in the pixel at its middle, so it takes
  // that pixel's density and needs no read of its own.
  float density = grid.size == smallStar
    ? pixelDensity
    : skyDensityAndWarmthAt(direction).x;
  float chance = mix(
    grid.emptyChance,
    grid.denseChance,
    smoothstep(emptySkyDensity, denseCloudDensity, density)
  );
  if (hash.x >= chance) return none;
  // Reuse hash.x for the kind: below chance, hash.x / chance is spread evenly
  // from 0 to 1.
  return Star(direction, grid.size, hash.x / chance, floor(hash.w * 997.0));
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
  if (max(abs(offset.x), abs(offset.y)) > maxShapeReach) return noStar;
  // A third of the large stars are wide.
  if (star.size == largeStar) variant = star.kind < 1.0 / 3.0 ? 1.0 : 0.0;
  float tile = (star.size - mediumStar) * 8.0 + variant * 4.0 + twinkle + 1.0;
  float tileWidth = 2.0 * maxShapeReach + 1.0;
  vec2 texel = vec2(
    tile * tileWidth + offset.x + maxShapeReach + 0.5,
    offset.y + maxShapeReach + 0.5
  );
  float stored =
    texture(uStarShapes, texel / vec2(shapeTiles, 1.0) / tileWidth).r;
  return floor(stored * 4.0 + 0.5) - 1.0;
}

// The tone of grid's large stars that the pixel with rays shows, or noStar.
//
// Large stars are big next to their cells, so the margins would hold them in
// a small part of each cell. In thick clouds, where most cells have a star,
// they would line up in rows and columns. So each row of cells is shifted by
// its own random amount, which breaks the columns, and a star's middle may
// be anywhere in its cell's height, which breaks the rows. A star can then
// reach into the row above or below, so the pixel checks its own cell and
// the one over it in the nearer row.
float largeStarTone(
  StarGrid grid,
  CubeFace face,
  vec2 angles,
  SkyRays rays,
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
      vec2 offset = artPixelsFromStar(star, rays.here, stretch);
      tone = max(tone, toneAt(star, offset));
    }
  }
  return tone;
}

// The tone of the stars that the pixel with rays shows, or noStar.
// pixelDensity is the nebula's density at the pixel.
float skyStarTone(SkyRays rays, SkyStretch stretch, float pixelDensity) {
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
      uStarEmptyChances[size],
      uStarDenseChances[size],
      uStarMargins[size]
    );
    if (size == 2) {
      tone = max(
        tone,
        largeStarTone(grid, face, angles, rays, stretch, pixelDensity)
      );
    } else {
      Star star = starInCell(grid, face, angles, pixelDensity);
      if (star.size != noStar) {
        vec2 offset = artPixelsFromStar(star, rays.here, stretch);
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
