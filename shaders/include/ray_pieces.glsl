// Follows one piece of a ray, for scene.frag: finds the bodies on it, and adds
// up the hole's light in front of, between and behind them.

// The hole's light along a ray, in three layers: in front of the first body,
// between the two bodies, and behind the second.
struct LayeredLight {
  vec3 front;
  vec3 middle;
  vec3 back;
};

// How far from a the front and the middle layer end, on the piece of the ray
// that starts at a. hadFront and hadBack say if the ray met the front and the
// back body before a.
vec2 layerEnds(
  vec3 a,
  float len,
  bool hadFront,
  bool hadBack,
  Hit front,
  Hit back
) {
  return vec2(
    hadFront ? 0.0 : front.slot >= 0 ? distance(a, front.point) : len,
    hadBack ? 0.0 : back.slot >= 0 ? distance(a, back.point) : len
  );
}

// The layer that the ray is in: 0 before it meets a body, 1 after the first
// body, 2 after the second.
int layerBehind(Hit front, Hit back) {
  return front.slot < 0 ? 0 : back.slot < 0 ? 1 : 2;
}

void addLight(vec3 light, int layer, inout LayeredLight sum) {
  if (layer == 0) {
    sum.front += light;
  } else if (layer == 1) {
    sum.middle += light;
  } else {
    sum.back += light;
  }
}

// Follows a straight piece of the ray, of length len. Adds the bodies that it
// meets to front and back, and the hole's light to emission.
void straightPiece(
  vec3 origin,
  vec3 direction,
  float len,
  float unit,
  float sphere,
  inout Hit front,
  inout Hit back,
  inout LayeredLight emission
) {
  bool hadFront = front.slot >= 0;
  bool hadBack = back.slot >= 0;
  findBodies(origin, direction, len, front, back);
  if (uPlaceholders > 0.5) return;
  // Most pieces meet no new body, so all their light goes to one layer. This
  // skips the slow loop below.
  if (hadFront == (front.slot >= 0) && hadBack == (back.slot >= 0)) {
    addLight(straightLight(origin, direction, len, unit, sphere),
      layerBehind(front, back), emission);
    return;
  }
  vec2 ends = layerEnds(origin, len, hadFront, hadBack, front, back);
  float start = 0.0;
  for (int layer = 0; layer < 3; layer++) {
    float end = layer == 0 ? ends.x : layer == 1 ? ends.y : len;
    if (end <= start) continue;
    vec3 light = straightLight(origin + direction * start, direction,
      end - start, unit, sphere);
    addLight(light, layer, emission);
    start = end;
  }
}

// Follows a piece of the bent ray inside the lensing sphere, from a to b, in
// hole units. Adds the bodies that it meets to front and back, and the hole's
// light to emission. Looks only for the bodies in candidates.
void bentPiece(
  vec3 a,
  vec3 b,
  float unit,
  float sphere,
  bvec4 candidates,
  inout Hit front,
  inout Hit back,
  inout LayeredLight emission
) {
  bool hadFront = front.slot >= 0;
  bool hadBack = back.slot >= 0;
  if (any(candidates)) {
    findBodiesInside(a * unit, b * unit, candidates, front, back);
  }
  if (uPlaceholders > 0.5) return;
  if (hadFront == (front.slot >= 0) && hadBack == (back.slot >= 0)) {
    addLight(lightAlong(a, b, sphere, true), layerBehind(front, back),
      emission);
    return;
  }
  float len = distance(a, b);
  vec2 ends = layerEnds(a * unit, len * unit, hadFront, hadBack, front,
    back) / (len * unit);
  float start = 0.0;
  for (int layer = 0; layer < 3; layer++) {
    float end = layer == 0 ? ends.x : layer == 1 ? ends.y : 1.0;
    if (end <= start) continue;
    vec3 light = lightAlong(mix(a, b, start), mix(a, b, end), sphere, true);
    addLight(light, layer, emission);
    start = end;
  }
}
