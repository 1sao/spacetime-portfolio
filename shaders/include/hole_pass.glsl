// How a ray from the camera passes the hole.

// The radius of the sphere that the hole bends rays in.
uniform float uLensingRadius;
// The radius of the hole's shadow, the sphere that no light leaves.
uniform float uHoleShadowRadius;

struct HolePass {
  // The ray's direction, as it leaves the camera.
  vec3 direction;
  // From the hole to the straight ray's nearest point, of length 1.
  vec3 across;
  // How far from the hole that point is, as a share of the lensing sphere's
  // radius.
  float share;
  bool isBent;
  bool isCaught;
  // How far the ray goes to the lensing sphere, or if it is not bent, to the
  // shadow that catches it. noHit if it meets neither.
  float len;
};

HolePass passHole(vec3 direction) {
  float along = -dot(uCamera, direction);
  vec3 nearest = uCamera + along * direction;
  float b = length(nearest);
  bool isCaught = along > 0.0 && b < uHoleShadowRadius;
  bool isBent = along > 0.0 && b < uLensingRadius &&
    dot(uCamera, uCamera) > uLensingRadius * uLensingRadius;
  float len = noHit;
  if (isBent) {
    len = along - sqrt(uLensingRadius * uLensingRadius - b * b);
  } else if (isCaught) {
    len = along - sqrt(uHoleShadowRadius * uHoleShadowRadius - b * b);
  }
  vec3 across = b > 1e-6 ? nearest / b : uUp;
  return HolePass(
    direction,
    across,
    b / uLensingRadius,
    isBent,
    isCaught,
    len
  );
}

// Point k of the bent path, in hole units. sphere is the lensing sphere's
// radius, in hole units.
vec3 pathPoint(HolePass pass, int k, float sphere) {
  vec2 xy = (vec2(
    pathValue(pass.share, float(k)),
    pathValue(pass.share, float(k + pathPoints))
  ) * 2.0 - 1.0) * sphere;
  return xy.x * pass.direction + xy.y * pass.across;
}

// The angle by which the hole turns a bent ray toward itself, in rad.
float turnOf(HolePass pass) {
  return pathValue(pass.share, turnRow) * turnLimit;
}

// The ray's direction after the lensing sphere. It is turned toward the hole.
vec3 directionAfter(HolePass pass) {
  float turn = turnOf(pass);
  return cos(turn) * pass.direction - sin(turn) * pass.across;
}

// The glow that the ray gathers in the lensing sphere.
vec3 glowAlong(HolePass pass) {
  return uGlowColor * pathValue(pass.share, glowRow) * glowLimit;
}
