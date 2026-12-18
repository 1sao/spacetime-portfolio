// Stars of a few squares each, at random places on the sky: at most one in
// each cell of a grid on each face of a cube around the camera. Needs
// camera.glsl and panorama.glsl.

// The cells across a face of the cube, for small, medium and large stars.
uniform vec3 uStarCells;
// The average chance that a cell has a star, for each size.
uniform vec3 uStarChances;
// The least distance from a cell's edge to its star, for each size, in the
// face's units: a face is 2 across.
uniform vec3 uStarMargins;
// How many twinkle steps have passed. Each star adds its own phase, so that
// the stars twinkle at different times.
uniform float uTwinkleStep;
// The shapes of medium and large stars (StarShapes), in tiles of
// 2 * shapeReach + 1 art pixels: red is the tone plus 1, over 4.
uniform sampler2D uStarShapes;

const float shapeReach = 9.0;
const float shapeTiles = 16.0;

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
// Equal steps of the face's own units give cells near its corners about a
// fifth of the sky of a cell in its middle, and so about five times as many
// stars.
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

// The whole art pixels from the star in direction star to this pixel, whose
// ray comes from direction ray, on the panorama with no hole.
//
// Measure on the panorama, not in the camera's view, because the panorama
// stretches the sky sideways away from its horizon. Measured in the camera's
// view, that stretch would stretch the stars too.
vec2 offsetFrom(vec3 star, vec3 ray) {
  vec2 turn = panoramaAnglesOf(star) - panoramaAnglesOf(ray);
  turn.x = mod(turn.x + holePi, 2.0 * holePi) - holePi;
  return floor(screenOffsetOf(turn * uFocalLength) * uScale + 0.5);
}

// 1 or 2 for a moment when the star is larger, -1 when it is smaller, and 0
// for most of the time. size is 0 for small stars, 1 for medium, 2 for large.
float twinkleOf(float size, float phase) {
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

// The tone of the stars at random places on the sky that this pixel shows, or
// -1 for none. ray is the direction that its ray comes from, after the hole
// bends it.
float skyStarTone(vec3 ray) {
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
        toneAt(
          offsetFrom(directionAt(face, starPlace), ray),
          float(size),
          more.x,
          floor(more.y * 997.0)
        )
      );
    }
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
