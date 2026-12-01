// Which bodies a ray meets, for scene.frag.

// How far the ray from origin along direction travels before it meets the
// body, or noHit. For a ringed body, the rings' whole width counts, gaps
// included, but not the space between the planet and its rings.
// ringLayout is in planet radii (RingedLook.ringLayout).
float distanceToBody(
  vec3 origin,
  vec3 direction,
  vec4 body,
  vec4 slot,
  vec4 ringLayout
) {
  float kind = slot.w;
  if (uPlaceholders > 0.5 || kind == flatKind) {
    return distanceToSphere(origin, direction, body);
  }
  if (kind == keplerKind) {
    return distanceToSphere(
      origin,
      direction,
      vec4(body.xyz, body.w * keplerGlowRadius)
    );
  }

  float halfWidth = ringHalfWidth(ringLayout);
  float reach = max(ringLayout.x + halfWidth, 1.0);
  vec3 toCenter = body.xyz - origin;
  bool isInside = length(toCenter) < body.w * reach;
  if (
    !isInside &&
    distanceToSphere(origin, direction, vec4(body.xyz, body.w * reach)) ==
      noHit
  ) {
    return noHit;
  }

  float planet = distanceToSphere(origin, direction, body);
  vec3 axis = slot.xyz;
  float across = dot(direction, axis);
  if (abs(across) < 1e-6) return planet;
  float toPlane = dot(toCenter, axis) / across;
  if (toPlane <= 0.0) return planet;
  float ringRadius = length(origin + direction * toPlane - body.xyz) / body.w;
  bool isInRings =
    halfWidth > 0.0 && abs(ringRadius - ringLayout.x) <= halfWidth;
  return isInRings ? min(planet, toPlane) : planet;
}

// A body that a ray meets: how far the ray goes before it meets it, and
// the slot (-1 for none).
struct Meeting {
  float entry;
  int slot;
};

// Puts meeting into the nearest two so far.
void takeNearer(Meeting meeting, inout Meeting nearest, inout Meeting next) {
  if (meeting.entry < nearest.entry) {
    next = nearest;
    nearest = meeting;
  } else if (meeting.entry < next.entry) {
    next = meeting;
  }
}

// A body that the ray meets: its slot (-1 for none), the straight piece of
// the ray that meets it (its start and its direction), and the point where
// it meets the body.
struct Hit {
  int slot;
  vec3 origin;
  vec3 direction;
  vec3 point;
};

Hit noBody() {
  return Hit(-1, vec3(0.0), vec3(0.0), vec3(0.0));
}

Hit hitOf(Meeting meeting, vec3 origin, vec3 direction) {
  return Hit(
    meeting.slot,
    origin,
    direction,
    origin + direction * meeting.entry
  );
}

// The body in slot meets the ray from origin along direction within len:
// puts it into the nearest two so far, unless the ray has met it before.
void meetBody(
  int slot,
  vec4 body,
  vec4 slotInfo,
  vec4 ringLayout,
  vec3 origin,
  vec3 direction,
  float len,
  Hit front,
  Hit back,
  inout Meeting nearest,
  inout Meeting next
) {
  if (front.slot == slot || back.slot == slot) return;
  float entry = distanceToBody(origin, direction, body, slotInfo, ringLayout);
  if (entry < len) takeNearer(Meeting(entry, slot), nearest, next);
}

// Adds nearest and next, the bodies that one piece of the ray meets, to
// front and back, the first two bodies on the whole ray.
void keepMeetings(
  Meeting nearest,
  Meeting next,
  vec3 origin,
  vec3 direction,
  inout Hit front,
  inout Hit back
) {
  if (nearest.slot < 0) return;
  if (front.slot >= 0) {
    back = hitOf(nearest, origin, direction);
    return;
  }
  front = hitOf(nearest, origin, direction);
  if (next.slot >= 0) back = hitOf(next, origin, direction);
}

// Adds the bodies that the straight piece from origin along direction
// meets within len to the first two bodies along the ray, front and back.
void findBodies(
  vec3 origin,
  vec3 direction,
  float len,
  inout Hit front,
  inout Hit back
) {
  if (back.slot >= 0) return;
  Meeting nearest = Meeting(noHit, -1);
  Meeting next = nearest;
  meetBody(0, uBody0, uSlot0, uLook0[ringLayoutElement], origin, direction,
    len, front, back, nearest, next);
  meetBody(1, uBody1, uSlot1, uLook1[ringLayoutElement], origin, direction,
    len, front, back, nearest, next);
  meetBody(2, uBody2, uSlot2, uLook2[ringLayoutElement], origin, direction,
    len, front, back, nearest, next);
  meetBody(3, uBody3, uSlot3, uLook3[ringLayoutElement], origin, direction,
    len, front, back, nearest, next);
  keepMeetings(nearest, next, origin, direction, front, back);
}

// Whether the piece from a to b can come within reach of the center of
// body: whether its distances from the hole overlap the body's shell.
bool canMeet(vec3 a, vec3 b, vec4 body, float reach) {
  vec3 piece = b - a;
  float t = clamp(-dot(a, piece) / max(dot(piece, piece), 1e-12), 0.0, 1.0);
  float nearest = length(a + piece * t);
  float furthest = max(length(a), length(b));
  float center = length(body.xyz);
  return nearest < center + reach && furthest > center - reach;
}

// As findBodies, for the piece of the bent path from a to b inside the
// lensing sphere, and only for the slots in candidates.
void findBodiesInside(
  vec3 a,
  vec3 b,
  bvec4 candidates,
  inout Hit front,
  inout Hit back
) {
  if (back.slot >= 0) return;
  vec3 direction = b - a;
  float len = length(direction);
  if (len <= 0.0) return;
  direction /= len;
  Meeting nearest = Meeting(noHit, -1);
  Meeting next = nearest;
  if (candidates.x && canMeet(a, b, uBody0, uBodiesInLensingRadius.x)) {
    meetBody(0, uBody0, uSlot0, uLook0[ringLayoutElement], a, direction,
      len, front, back, nearest, next);
  }
  if (candidates.y && canMeet(a, b, uBody1, uBodiesInLensingRadius.y)) {
    meetBody(1, uBody1, uSlot1, uLook1[ringLayoutElement], a, direction,
      len, front, back, nearest, next);
  }
  if (candidates.z && canMeet(a, b, uBody2, uBodiesInLensingRadius.z)) {
    meetBody(2, uBody2, uSlot2, uLook2[ringLayoutElement], a, direction,
      len, front, back, nearest, next);
  }
  if (candidates.w && canMeet(a, b, uBody3, uBodiesInLensingRadius.w)) {
    meetBody(3, uBody3, uSlot3, uLook3[ringLayoutElement], a, direction,
      len, front, back, nearest, next);
  }
  keepMeetings(nearest, next, a, direction, front, back);
}
