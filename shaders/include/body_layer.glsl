// One body, on the rays that the hole bends too. The file that includes
// this one defines distanceToBody(origin, direction) and
// shadeBody(pixel, origin, direction).

// The pieces of a bent ray are numbered: firstPiece is the one to the lensing
// sphere, then come the short ones along the bent path inside it, and lastPiece
// is the one after it. A ray that is not bent has only firstPiece.
const int firstPiece = 0;
const int lastPiece = pathPoints + 1;
const int noPiece = -1;

// The most that a ray turns, in rad, and still shows a body. Rays that turn
// more pass within a few art pixels of the shadow's edge. A body there would be
// a few bright pixels that flicker as the camera moves.
const float maxTurnToBody = 1.4;

// The first point where a ray meets the body: on which piece, where that piece
// starts and goes, and how far along it the point is. piece is noPiece if the
// ray misses the body.
struct BodyHit {
  int piece;
  vec3 start;
  vec3 direction;
  float entry;
};

BodyHit missedBody() {
  return BodyHit(noPiece, vec3(0.0), vec3(0.0), noHit);
}

BodyHit findBody(HolePass pass) {
  float entry = distanceToBody(uCamera, pass.direction);
  if (entry < pass.len) {
    return BodyHit(firstPiece, uCamera, pass.direction, entry);
  }
  if (!pass.isBent) return missedBody();

  // The hole pulls the ray only toward itself, so the path stays in the plane
  // through the hole and the straight ray. Only a body in the lensing radius
  // and near that plane can meet it.
  vec3 normal = cross(pass.direction, pass.across);
  bool canMeetPath = abs(dot(uBody.xyz, normal)) < uReachInLensingRadius;
  vec3 point = uCamera + pass.direction * pass.len;
  for (int k = 0; k < pathPoints; k++) {
    if (!canMeetPath) break;
    vec3 next = pathPoint(pass, k, uLensingRadius);
    float len = distance(next, point);
    // The points after the path's end are all its last point.
    if (len < 1e-4 * holeUnit(uDiskOuter)) break;
    vec3 direction = (next - point) / len;
    entry = distanceToBody(point, direction);
    if (entry < len) return BodyHit(k + 1, point, direction, entry);
    point = next;
  }
  if (pass.isCaught || turnOf(pass) > maxTurnToBody) return missedBody();

  point = pathPoint(pass, pathPoints - 1, uLensingRadius);
  vec3 direction = directionAfter(pass);
  entry = distanceToBody(point, direction);
  if (entry == noHit) return missedBody();
  return BodyHit(lastPiece, point, direction, entry);
}

// The hole's light along the ray, up to hit.
vec3 lightBefore(BodyHit hit, HolePass pass) {
  float unit = holeUnit(uDiskOuter);
  float sphere = uLensingRadius / unit;
  vec3 hitPoint = hit.start + hit.direction * hit.entry;
  vec3 glow = flowingGlow(
    glowAlong(pass),
    pass.across,
    pass.direction,
    pass.share,
    uHoleShadowRadius / uLensingRadius
  );
  vec3 light = hit.piece == lastPiece ? glow : vec3(0.0);
  vec3 point = uCamera;
  // One call of straightLight, because Direct3D compiles a copy of it for each
  // call.
  for (int piece = firstPiece; piece <= lastPiece; piece++) {
    vec3 next = hitPoint;
    if (piece == firstPiece && hit.piece != firstPiece) {
      next = point + pass.direction * pass.len;
    } else if (piece < hit.piece) {
      next = pathPoint(pass, piece - 1, uLensingRadius);
    }
    float len = distance(point, next);
    // Not in an if (see hole_light.glsl): a piece that is too short gets a
    // length of 0, and so no light.
    float lightLength = len > 1e-4 * unit ? len : 0.0;
    vec3 direction = len > 0.0 ? (next - point) / len : pass.direction;
    light += straightLight(point, direction, lightLength, unit, sphere);
    if (piece == hit.piece) break;
    point = next;
  }
  return light;
}

// The premultiplied color and the coverage at pixel. The body is drawn over all
// of the hole's light, so its color has the light in front of it again.
vec4 bodyLayerColor(vec2 pixel) {
  HolePass pass = passHole(rayThrough(pixel));
  BodyHit hit = findBody(pass);
  if (hit.piece == noPiece) return vec4(0.0);
  vec3 light = grade(lightBefore(hit, pass));
  vec4 color = shadeBody(pixel, hit.start, hit.direction);
  return vec4(color.rgb + light * color.a, color.a);
}
