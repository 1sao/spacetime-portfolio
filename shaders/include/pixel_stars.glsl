// Stars of a few squares each, at random places on the sky: at most one in
// each cell of a grid on each face of a cube around the camera. Needs
// camera.glsl.

// The cells across a face of the cube, for small, medium and large stars. 0
// draws no stars.
uniform vec3 uStarCells;
// The chance that a cell has a star, for each size.
uniform vec3 uStarChances;
// The least distance from a cell's edge to its star, for each size, in the
// face's units: a face is 2 across.
uniform vec3 uStarMargins;
// The step of the twinkles, or -1 if the stars do not twinkle.
uniform float uTwinkleStep;
// For small, medium and large stars, how much longer than the star a thin arc
// is that the star becomes where the hole stretches the sky, in art pixels
// for each time past 1 that the hole stretches it. Below 2 art pixels longer,
// the star keeps its shape, stretched as the sky is. 0 draws no arcs.
uniform vec3 uArcGains;
// The shapes of medium and large stars (StarShapes), in tiles of
// 2 * shapeReach + 1 art pixels: red is the tone plus 1, over 4.
uniform sampler2D uStarShapes;

const float shapeReach = 9.0;
const float shapeTiles = 16.0;
// The width of small, medium and large stars, in art pixels, without their
// twinkles.
const vec3 starWidths = vec3(1.0, 3.0, 9.0);

const float quarterTurn = 1.5707963;

// From dim to bright.
const vec3 starColor0 = vec3(0.290, 0.129, 0.322);
const vec3 starColor1 = vec3(0.690, 0.290, 0.549);
const vec3 starColor2 = vec3(0.949, 0.635, 0.769);
const vec3 starColor3 = vec3(1.0);

// Three numbers from 0 to 1 for a point with whole coordinates.
vec3 starHash(vec3 point) {
  point = fract(point * vec3(0.1031, 0.1030, 0.0973));
  point += dot(point, point.yxz + 33.33);
  return fract((point.xxy + point.yxx) * point.zyx);
}

struct CubeFace {
  float index;
  // The direction to the face's middle, and its two axes, each of length 1.
  vec3 middle;
  vec3 across;
  vec3 up;
};

CubeFace faceOf(vec3 direction) {
  vec3 size = abs(direction);
  if (size.x >= size.y && size.x >= size.z) {
    float side = direction.x >= 0.0 ? 1.0 : -1.0;
    return CubeFace(
      side > 0.0 ? 0.0 : 1.0,
      vec3(side, 0.0, 0.0),
      vec3(0.0, 1.0, 0.0),
      vec3(0.0, 0.0, 1.0)
    );
  }
  if (size.y >= size.z) {
    float side = direction.y >= 0.0 ? 1.0 : -1.0;
    return CubeFace(
      side > 0.0 ? 2.0 : 3.0,
      vec3(0.0, side, 0.0),
      vec3(0.0, 0.0, 1.0),
      vec3(1.0, 0.0, 0.0)
    );
  }
  float side = direction.z >= 0.0 ? 1.0 : -1.0;
  return CubeFace(
    side > 0.0 ? 4.0 : 5.0,
    vec3(0.0, 0.0, side),
    vec3(1.0, 0.0, 0.0),
    vec3(0.0, 1.0, 0.0)
  );
}

// Where direction is on face, from -1 to 1 on each axis, in equal angles.
// Equal steps of the face's own units give cells near its corners a third of
// the angle across, and so three times as many stars.
vec2 placeOn(CubeFace face, vec3 direction) {
  vec2 slope =
    vec2(dot(direction, face.across), dot(direction, face.up)) /
    dot(direction, face.middle);
  return atan(slope) / (0.5 * quarterTurn);
}

vec3 directionAt(CubeFace face, vec2 place) {
  vec2 slope = tan(place * 0.5 * quarterTurn);
  return normalize(face.middle + slope.x * face.across + slope.y * face.up);
}

// Where direction lands on this layer, in art pixels from its top left.
vec2 artPixelOf(vec3 direction) {
  vec2 slope =
    vec2(dot(direction, uRight), -dot(direction, uUp)) /
    dot(direction, uForward);
  return (uTargetPixel + slope * uFocalLength) * uScale + uBorder;
}

// Where the ray in direction ray comes from in the sky, from the star in
// direction star, in art pixels of an unbent view.
vec2 skyOffsetFrom(vec3 star, vec3 ray) {
  if (dot(star, uForward) > 0.05 && dot(ray, uForward) > 0.05) {
    return artPixelOf(ray) - artPixelOf(star);
  }
  // Near the hole, a ray can come from behind the camera. Measure the offset
  // around the star there.
  vec3 right = normalize(uRight - dot(uRight, star) * star);
  vec3 up = normalize(uUp - dot(uUp, star) * star);
  return vec2(dot(ray, right), -dot(ray, up)) / dot(ray, star) *
    uFocalLength * uScale;
}

// How the screen's art pixels map to the sky's, around the pixel whose ray
// comes from direction ray. rayRight and rayDown are those of the pixels to
// the right and below.
struct SkyScale {
  // From the sky's art pixels to the screen's.
  mat2 screenPerSky;
  // How much larger the hole makes the sky here, by area.
  float magnification;
  // The screen's direction in which the hole stretches the sky most, of
  // length 1, and how much it stretches it there.
  vec2 arcAxis;
  float arcStretch;
};

SkyScale skyScaleAt(vec3 ray, vec3 rayRight, vec3 rayDown) {
  // The sky's art pixels for each art pixel of the screen, on each axis.
  mat2 skyPerScreen =
    mat2(skyOffsetFrom(ray, rayRight), skyOffsetFrom(ray, rayDown));
  float determinant = skyPerScreen[0][0] * skyPerScreen[1][1] -
    skyPerScreen[1][0] * skyPerScreen[0][1];
  float size = max(abs(determinant), 1e-6);
  mat2 screenPerSky = mat2(
    skyPerScreen[1][1], -skyPerScreen[0][1],
    -skyPerScreen[1][0], skyPerScreen[0][0]
  ) / (sign(determinant) * size);
  // The largest eigenvalue of screenPerSky times its transpose, and its
  // eigenvector.
  float a = dot(vec2(screenPerSky[0][0], screenPerSky[1][0]),
    vec2(screenPerSky[0][0], screenPerSky[1][0]));
  float c = dot(vec2(screenPerSky[0][1], screenPerSky[1][1]),
    vec2(screenPerSky[0][1], screenPerSky[1][1]));
  float b = screenPerSky[0][0] * screenPerSky[0][1] +
    screenPerSky[1][0] * screenPerSky[1][1];
  float largest = 0.5 * (a + c) + sqrt(0.25 * (a - c) * (a - c) + b * b);
  vec2 axis = abs(b) > 1e-6 ? vec2(b, largest - a)
    : a >= c ? vec2(1.0, 0.0)
    : vec2(0.0, 1.0);
  return SkyScale(screenPerSky, 1.0 / size, normalize(axis), sqrt(largest));
}

// The whole art pixels from the star in direction star to this pixel, whose
// ray comes from direction ray.
//
// Each square of a star gets one whole offset, so that a star keeps its shape
// wherever it is on the grid. Where the hole makes the sky larger, the star
// grows with it, to an arc. Where the hole makes it smaller, the star keeps
// its size on the screen: thinner than an art pixel, most pixels would miss it.
vec2 offsetFrom(vec3 star, vec3 ray, SkyScale scale) {
  vec2 sky = skyOffsetFrom(star, ray);
  vec2 screen = scale.screenPerSky * sky;
  float screenLength = length(screen);
  if (screenLength > 0.0) screen *= min(length(sky) / screenLength, 1.0);
  return floor(screen + 0.5);
}

// 1 or 2 for a moment when the star is larger, -1 when it is smaller, and 0
// for most of the time. size is 0 for small stars, 1 for medium, 2 for large.
float twinkleOf(float size, float phase) {
  if (uTwinkleStep < 0.0) return 0.0;
  float step = mod(uTwinkleStep + phase, size == 0.0 ? 40.0 : 23.0);
  if (step < 0.5 || abs(step - 2.0) < 0.5) return 1.0;
  if (abs(step - 1.0) < 0.5) return size == 0.0 ? 1.0 : 2.0;
  if (abs(step - 9.0) < 0.5 || abs(step - 10.0) < 0.5) return -1.0;
  return 0.0;
}

// The tone, from 0 (dim) to 3 (bright), of the square at offset from a star's
// middle, or -1 for none. kind and phase are random, from 0 to 1 and to 997.
float toneAt(vec2 offset, float size, float kind, float phase) {
  float twinkle = twinkleOf(size, phase);
  float variant = mod(phase, 2.0) >= 1.0 ? 1.0 : 0.0;
  if (size == 0.0) {
    if (offset != vec2(0.0)) return -1.0;
    // A third of the small stars are brighter than the others.
    float brightness = kind < 2.0 / 3.0 ? 0.0 : 1.0;
    return clamp(brightness + variant + twinkle, 0.0, 3.0);
  }
  if (max(abs(offset.x), abs(offset.y)) > shapeReach) return -1.0;
  // A third of the large stars are wide.
  if (size == 2.0) variant = kind < 1.0 / 3.0 ? 1.0 : 0.0;
  float tile = (size - 1.0) * 8.0 + variant * 4.0 + twinkle + 1.0;
  vec2 texel = vec2(
    tile * (2.0 * shapeReach + 1.0) + offset.x + shapeReach + 0.5,
    offset.y + shapeReach + 0.5
  );
  float stored = texture(
    uStarShapes,
    texel / vec2(shapeTiles, 1.0) / (2.0 * shapeReach + 1.0)
  ).r;
  return floor(stored * 4.0 + 0.5) - 1.0;
}

// The tone of a thin arc along axis, arcLength art pixels long, whose middle is
// screen art pixels from this pixel. Its middle has tone brightest, and it
// fades to its ends.
float arcTone(vec2 screen, vec2 axis, float arcLength, float brightest) {
  float along = abs(dot(screen, axis));
  float across = abs(dot(screen, vec2(-axis.y, axis.x)));
  float halfLength = 0.5 * arcLength;
  if (across >= 0.5 || along > halfLength) return -1.0;
  float share = along / halfLength;
  return max(brightest - (share < 0.2 ? 0.0 : share < 0.55 ? 1.0 : 2.0), 0.0);
}

// The tone, from 0 (dim) to 3 (bright), of the square of the star in
// direction star that this pixel shows, or -1 for none. ray is the direction
// that the pixel's ray comes from, and scale is the hole's stretch there. size
// is 0 for small stars, 1 for medium, 2 for large. kind and phase are random,
// from 0 to 1 and to 997.
float starTone(
  vec3 star,
  float size,
  float kind,
  float phase,
  vec3 ray,
  SkyScale scale
) {
  // Where the hole stretches the sky by more than a little, draw the star as
  // a thin arc that is as much longer than the star as uArcGains says.
  // SkSL takes only a constant or a loop's index as an index.
  vec3 sizeIs = vec3(equal(vec3(size), vec3(0.0, 1.0, 2.0)));
  float arcGain = dot(uArcGains, sizeIs) * (scale.arcStretch - 1.0);
  if (arcGain >= 2.0) {
    float brightest = size > 0.0 ? 3.0 : kind < 2.0 / 3.0 ? 1.0 : 2.0;
    return arcTone(
      scale.screenPerSky * skyOffsetFrom(star, ray),
      scale.arcAxis,
      dot(starWidths, sizeIs) + arcGain,
      brightest
    );
  }
  return toneAt(offsetFrom(star, ray, scale), size, kind, phase);
}

// The tone of the stars at random places on the sky that this pixel shows, or
// -1 for none. ray is the direction that its ray comes from, after the hole
// bends it, and scale is the hole's stretch there.
float skyStarTone(vec3 ray, SkyScale scale) {
  if (uStarCells.x <= 0.0) return -1.0;
  // Where the hole makes the sky much smaller, its stars would crowd: leave
  // them out, or make them dimmer.
  if (scale.magnification < 0.2) return -1.0;
  CubeFace face = faceOf(ray);
  vec2 place = placeOn(face, ray);
  float tone = -1.0;
  // A loop, so Direct3D compiles one copy of the test.
  for (int size = 0; size < 3; size++) {
    float cells = uStarCells[size];
    vec2 cell = floor((place * 0.5 + 0.5) * cells);
    vec3 hash = starHash(vec3(cell, face.index * 3.0 + float(size)) + 17.0);
    if (hash.x < uStarChances[size]) {
      float cellWidth = 2.0 / cells;
      float margin = uStarMargins[size];
      vec2 starPlace = -1.0 + cell * cellWidth + margin +
        hash.yz * (cellWidth - 2.0 * margin);
      vec3 more = starHash(hash * 1000.0);
      tone = max(
        tone,
        starTone(
          directionAt(face, starPlace),
          float(size),
          more.x,
          floor(more.y * 997.0),
          ray,
          scale
        )
      );
    }
  }
  if (tone >= 0.0 && scale.magnification < 0.6) tone = max(tone - 1.0, 0.0);
  return tone;
}

// The color of a star's square of tone, or black for a tone below 0.
vec3 starColorOf(float tone) {
  if (tone < 0.0) return vec3(0.0);
  return tone < 0.5 ? starColor0
    : tone < 1.5 ? starColor1
    : tone < 2.5 ? starColor2
    : starColor3;
}
