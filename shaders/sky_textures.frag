#version 460 core

// The sky image that sky_image.glsl reads, baked once at load by
// lib/scene/pixel_art/sky/sky_textures.dart: the nebula on the faces of the
// cube around the camera, in two rows of three.
//
// Red is the density: large clouds of smooth noise, with round puffs in and
// near them. Green is the warmth, from a noise with large shapes. The colors
// are not baked, because a blend of two colors can match a third art color,
// and shows as a speck.

#include <flutter/runtime_effect.glsl>
#include "include/sky/cube_face.glsl"
#include "include/sky/sky_hash.glsl"

// The image's cells across a face. Each cell is one pixel.
uniform float uSkyCells;
// Moves every noise, so that each seed gives another sky.
uniform float uSeed;

out vec4 fragColor;

// The size of the large clouds, in radians.
const float cloudSize = 0.5;
// Spread the clouds' noise to about -1 to 1, and move it so that about half of
// the sky has clouds.
const float cloudSpread = 1.3;
const float cloudShift = 0.03;
// Where thick clouds start, and how fast they rise from there, as a share of
// thinner clouds. At 1, all thick clouds would reach the lightest tone.
const float thickCloudStart = 0.3;
const float thickCloudRise = 0.25;
// The size of the warmth noise's shapes, in radians.
const float warmthSize = 0.8;
// The boxes of the puffs' grid along one radius of the sphere of directions.
// Each box has one puff.
const float puffBoxesPerRadius = 32.0;
// The smallest and the largest radius of a puff, as a share of a box. Above
// 1, a puff would reach past the boxes around its own, which puffsToward does
// not read.
const float minPuffRadius = 0.4;
const float maxPuffRadius = 1.0;
// How much a puff of the largest radius adds to the density at its middle,
// in the large clouds.
const float puffStrength = 0.35;
// Puffs start to show a little outside the large clouds, and show in full
// puffFadeWidth later, so that the empty sky stays empty, and the clouds'
// edges are round.
const float puffFadeStart = -0.25;
const float puffFadeWidth = 0.45;
// The most that a puff moves the sky's warmth. Before it is stored, a warmth
// below 0 picks the cold ramp, and 0 or more the warm ramp.
const float maxPuffWarmthChange = 0.3;
// Where the warmth reads the same noise as the clouds, away from the clouds'
// part of it, so that the warmth does not follow the clouds.
const vec3 warmthNoiseOffset = vec3(57.0);

// Smooth random noise at point, from about -0.7 to 0.7.
float gradientNoise(vec3 point) {
  vec3 box = floor(point);
  vec3 inBox = point - box;
  vec3 fade = inBox * inBox * inBox * (inBox * (inBox * 6.0 - 15.0) + 10.0);
  float sum = 0.0;
  // The box's corners: x counts first, then y, then z.
  for (int corner = 0; corner < 8; corner++) {
    float index = float(corner);
    vec3 offset = vec3(
      mod(index, 2.0),
      mod(floor(index / 2.0), 2.0),
      floor(index / 4.0)
    );
    vec3 slope = hash33(box + offset + uSeed) * 2.0 - 1.0;
    vec3 weights = mix(1.0 - fade, fade, offset);
    sum += dot(slope, inBox - offset) * weights.x * weights.y * weights.z;
  }
  return sum;
}

// How thick the large clouds are toward direction. Below 0 is empty sky.
float cloudsToward(vec3 direction) {
  float clouds =
    cloudSpread * gradientNoise(direction / cloudSize) + cloudShift;
  return clouds > thickCloudStart
    ? thickCloudStart + thickCloudRise * (clouds - thickCloudStart)
    : clouds;
}

// A round puff in the grid of boxes. Seen from its front, it is a dome.
struct Puff {
  vec3 middle;
  // In boxes.
  float radius;
  // How much it moves the sky's warmth, as a share of maxPuffWarmthChange,
  // from -1 to 1.
  float warmthChange;
  // Random, from 0 to 1. The puff with the largest rank is in front. If two
  // are equal, it is the one that puffsToward reads first.
  float rank;
};

// The puff in box, at a random place in it.
Puff puffIn(vec3 box) {
  vec3 placeInBox = hash33(box - uSeed);
  // Take the traits from the lower digits of the place, which are random too,
  // but unrelated to it. This saves a hash. Past about 64, the hash runs out
  // of digits.
  vec3 traits = fract(placeInBox * 64.0);
  // Raise to a power above 1, so that small puffs are more common than large
  // ones.
  float radius = mix(minPuffRadius, maxPuffRadius, pow(traits.y, 1.5));
  return Puff(box + placeInBox, radius, traits.x * 2.0 - 1.0, traits.z);
}

// The height of puff's dome at point: 0 at its edge and outside it, up to 1
// in the middle of the largest puffs.
float domeHeightAt(vec3 point, Puff puff) {
  vec3 fromMiddle = point - puff.middle;
  return (puff.radius / maxPuffRadius) * sqrt(max(
    1.0 - dot(fromMiddle, fromMiddle) / (puff.radius * puff.radius),
    0.0
  ));
}

// The puffs, as seen in one direction.
struct Puffs {
  // The height of the highest dome there, or 0 where no puff is.
  float height;
  // Has the rank -1 where no puff is.
  Puff front;
};

// The puffs toward direction. A puff can reach into the boxes next to its own,
// so the loop reads the 27 boxes around the point.
Puffs puffsToward(vec3 direction) {
  vec3 point = direction * puffBoxesPerRadius;
  vec3 box = floor(point);
  Puffs puffs = Puffs(0.0, Puff(vec3(0.0), 0.0, 0.0, -1.0));
  for (int neighbor = 0; neighbor < 27; neighbor++) {
    float index = float(neighbor);
    vec3 offset = vec3(
      mod(index, 3.0),
      mod(floor(index / 3.0), 3.0),
      floor(index / 9.0)
    ) - 1.0;
    Puff puff = puffIn(box + offset);
    float height = domeHeightAt(point, puff);
    puffs.height = max(puffs.height, height);
    // Pick the front puff by its rank, not by the highest dome. Two domes are
    // equally high along a straight line, and a cold and a warm puff would
    // meet there, not at a round edge.
    if (height > 0.0 && puff.rank > puffs.front.rank) puffs.front = puff;
  }
  return puffs;
}

void main() {
  vec2 texel = floor(FlutterFragCoord().xy);
  vec2 faceCell = floor(texel / uSkyCells);
  CubeFace face = cubeFaceAt(faceCell.x + 3.0 * faceCell.y);
  vec2 inFace = texel - faceCell * uSkyCells + 0.5;
  vec3 direction = directionAt(face, (inFace / uSkyCells - 0.5) * quarterTurn);

  float clouds = cloudsToward(direction);
  Puffs puffs = puffsToward(direction);
  float puffsShown = clamp((clouds - puffFadeStart) / puffFadeWidth, 0.0, 1.0);
  float density = clouds + puffStrength * puffs.height * puffsShown;

  // Read the warmth noise at the middle of the front puff, so that the whole
  // puff takes one ramp. Then move each puff's warmth a little, so that cold
  // and warm puffs mix where cold and warm clouds meet.
  bool isInPuff = puffs.height > 0.0;
  float warmth = gradientNoise(
    (isInPuff ? normalize(puffs.front.middle) : direction) / warmthSize +
      warmthNoiseOffset
  ) + (isInPuff ? maxPuffWarmthChange * puffs.front.warmthChange : 0.0);
  // Store the warmth around 0.5, so that the border between the ramps, at 0,
  // stays inside 0 to 1.
  fragColor = vec4(
    clamp(density, 0.0, 1.0),
    clamp(0.5 + 0.5 * warmth, 0.0, 1.0),
    0.0,
    1.0
  );
}
