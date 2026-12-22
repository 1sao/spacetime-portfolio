#version 460 core

// The sky image that sky_image.glsl reads, baked once at load by
// lib/scene/pixel_art/sky/sky_textures.dart: the nebula on the faces of the
// cube around the camera, in two rows of three.
//
// Each cell holds two numbers, and sky_image.glsl turns them into a color
// when the sky is drawn. Red is the density: large clouds of smooth noise,
// with round puffs in and near the clouds, from 0 to 1. More density is a
// lighter tone. Green is the warmth, from a noise with large shapes, read
// once for each puff: below 0.5 picks the cold ramp, and 0.5 or more the warm
// ramp. The colors are not baked, because a blend of two colors can match a
// third art color, and shows as a speck.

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
// The most that a puff moves the sky's warmth. Before it is stored, a warmth
// below 0 picks the cold ramp, and 0 or more the warm ramp.
const float maxPuffWarmthChange = 0.3;
// Where the warmth reads the same noise as the clouds, away from the clouds'
// part of it, so that the warmth does not follow the clouds.
const vec3 warmthNoiseOffset = vec3(57.0);

// Gradient noise at point, around 0, from about -0.7 to 0.7.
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

// The large clouds toward direction: around 0, and over 0 where clouds are.
float cloudsToward(vec3 direction) {
  // Spread the noise to about -1 to 1, and move it so that about half of the
  // sky has clouds.
  float clouds = 1.3 * gradientNoise(direction / cloudSize) + 0.03;
  // Above 0.3, let the clouds rise only a quarter as fast. Without this, all
  // thick clouds reach the lightest tone.
  return clouds > 0.3 ? 0.3 + 0.25 * (clouds - 0.3) : clouds;
}

// The puffs, as seen in one direction.
struct Puffs {
  // The height of the highest dome there: 0 at a puff's edge and where no
  // puff is, up to 1 in the middle of the largest puffs.
  float height;
  // How much the front puff there moves the sky's warmth, as a share of
  // maxPuffWarmthChange, from -1 to 1.
  float warmthChange;
  // The direction of the front puff's middle.
  vec3 frontMiddle;
};

// The puffs toward direction. The puffs are one in each box of a grid in
// space, at a random place in the box, with a random radius. A puff can reach
// into the boxes next to its own, so the loop reads the 27 boxes around the
// point.
Puffs puffsToward(vec3 direction) {
  vec3 point = direction * puffBoxesPerRadius;
  vec3 box = floor(point);
  Puffs puffs = Puffs(0.0, 0.0, vec3(0.0));
  float frontRank = -1.0;
  for (int neighbor = 0; neighbor < 27; neighbor++) {
    float index = float(neighbor);
    vec3 offset = vec3(
      mod(index, 3.0),
      mod(floor(index / 3.0), 3.0),
      floor(index / 9.0)
    ) - 1.0;
    vec3 middleInBox = hash33(box + offset - uSeed);
    vec3 fromMiddle = point - (box + offset + middleInBox);
    // Take the radius, the warmth change and the rank from lower digits of
    // where the middle is in the box. They are random for each puff, like the
    // place, but unrelated to it, so the large puffs don't all sit high in
    // their boxes. Without this, they would need a hash of their own. Past
    // about 64, the hash runs out of digits.
    vec3 traits = fract(middleInBox * 64.0);
    // Raise to a power above 1, so that small puffs are more common than
    // large ones.
    float radius = mix(minPuffRadius, maxPuffRadius, pow(traits.y, 1.5));
    float height = (radius / maxPuffRadius) * sqrt(max(
      1.0 - dot(fromMiddle, fromMiddle) / (radius * radius),
      0.0
    ));
    puffs.height = max(puffs.height, height);
    // Take the warmth from the front puff, the one with the largest rank, a
    // random order, not from the highest dome. Two domes are equally high
    // along a straight line, and a cold and a warm puff would meet there. The
    // front puff keeps its warmth up to its round edge, and each cell picks
    // the same front puff, because the rank belongs to the puff.
    if (height > 0.0 && traits.z > frontRank) {
      frontRank = traits.z;
      puffs.warmthChange = traits.x * 2.0 - 1.0;
      puffs.frontMiddle = normalize(box + offset + middleInBox);
    }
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
  // Raise puffs only in and near the large clouds, so that the empty sky
  // stays empty, and the clouds' edges are round.
  float puffsShown = clamp((clouds + 0.25) / 0.45, 0.0, 1.0);
  float density = clouds + puffStrength * puffs.height * puffsShown;

  // Read the warmth noise at the middle of the front puff, so that the whole
  // puff takes one ramp. Read at each cell, the noise changes across a puff,
  // and where it crosses 0, it cuts the puff into a cold and a warm part.
  // Then move each puff's warmth a little, so that cold and warm puffs mix
  // where cold and warm clouds meet.
  bool isInPuff = puffs.height > 0.0;
  float warmth = gradientNoise(
    (isInPuff ? puffs.frontMiddle : direction) / warmthSize +
      warmthNoiseOffset
  ) + (isInPuff ? maxPuffWarmthChange * puffs.warmthChange : 0.0);
  // Store the warmth around 0.5, so that the border between the ramps, at 0,
  // stays inside 0 to 1.
  fragColor = vec4(
    clamp(density, 0.0, 1.0),
    clamp(0.5 + 0.5 * warmth, 0.0, 1.0),
    0.0,
    1.0
  );
}
