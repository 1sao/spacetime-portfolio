// Where a ray meets a sphere, for scene.frag.

// What distanceToSphere returns when the ray misses: farther than anything
// in the scene, so any hit is nearer.
const float noHit = 1e9;

// Where the line from origin along direction, which has length 1, is
// inside the sphere with center and radius: the distances along it to where
// it goes in and out, which can be behind origin. Both are noHit if the
// line misses the sphere.
vec2 sphereSpan(vec3 origin, vec3 direction, vec3 center, float radius) {
  // How far along the line it comes nearest the sphere's center.
  vec3 toCenter = center - origin;
  float alongToNearest = dot(toCenter, direction);
  // How near it comes, squared. The origin, the center and that nearest
  // point form a right-angled triangle, so this is Pythagoras.
  float nearestSquared =
    dot(toCenter, toCenter) - alongToNearest * alongToNearest;
  // The line is inside the sphere for the same length either side of its
  // nearest point: half the chord it cuts through the sphere, Pythagoras
  // again. If it passes farther from the center than the radius, this is
  // negative and the line misses.
  float halfChordSquared = radius * radius - nearestSquared;
  if (halfChordSquared < 0.0) return vec2(noHit);
  float halfChord = sqrt(halfChordSquared);
  return vec2(alongToNearest - halfChord, alongToNearest + halfChord);
}

// How far the ray from origin along direction, which has length 1, travels
// before it enters sphere, or noHit if it misses the sphere or enters it
// behind origin.
float distanceToSphere(vec3 origin, vec3 direction, vec4 sphere) {
  if (sphere.w <= 0.0) return noHit;
  float entry = sphereSpan(origin, direction, sphere.xyz, sphere.w).x;
  return entry > 0.0 ? entry : noHit;
}
