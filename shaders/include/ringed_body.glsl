// A body with the look of a ringed planet (planet_ringed.glsl): where a ray
// meets it, and its color there.

// body_uniforms.dart sets the elements.
Ringed ringedLook(Look look) {
  return Ringed(
    look.element0.rgb,
    look.element1.rgb,
    look.element2.rgb,
    look.element3.rgb,
    look.element4,
    look.element5.rgb,
    look.element6.rgb,
    look.element7.rgb,
    look.element8.rgb,
    look.element9 * ringedRadius,
    look.element10,
    look.element0.w,
    Gas(
      look.element2.w,
      look.element3.w,
      look.element7.w,
      look.element5.w,
      look.element6.w
    )
  );
}

// How far the ray from origin along direction travels before it meets the
// planet or its rings, or noHit. The rings' whole width counts, gaps included,
// but not the space between the planet and its rings. ringLayout is in planet
// radii (RingedLook.ringLayout).
float distanceToRinged(
  vec3 origin,
  vec3 direction,
  vec4 body,
  vec3 axis,
  vec4 ringLayout
) {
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
  float across = dot(direction, axis);
  if (abs(across) < 1e-6) return planet;
  float toPlane = dot(toCenter, axis) / across;
  if (toPlane <= 0.0) return planet;
  float ringRadius = length(origin + direction * toPlane - body.xyz) / body.w;
  bool isInRings =
    halfWidth > 0.0 && abs(ringRadius - ringLayout.x) <= halfWidth;
  return isInRings ? min(planet, toPlane) : planet;
}

// A ray in the planet's space.
struct RingedRay {
  vec3 origin;
  vec3 direction;
};

// Sample i of four in a rotated grid, in drawn pixels, for the pixel whose
// ray goes from origin in direction. The sample's ray turns from direction as
// the camera's ray through it turns from the pixel's, centerRay.
RingedRay ringedSample(
  BodySpace space,
  int i,
  vec2 pixel,
  vec3 origin,
  vec3 direction,
  vec3 centerRay
) {
  vec2 offset1 = vec2(1.0, 3.0) / 8.0 / uPixelRatio;
  vec2 offset2 = vec2(-3.0, 1.0) / 8.0 / uPixelRatio;
  vec2 offset = i == 0
    ? offset1
    : i == 1
      ? -offset1
      : i == 2
        ? offset2
        : -offset2;
  // Past the hole, origin is where the ray leaves the lensing sphere, and it
  // moves with the turn as a neighboring pixel's would.
  vec3 turn = rayThrough(pixel + offset) - centerRay;
  vec3 sampleOrigin = origin + turn * length(origin - uCamera);
  vec3 sampleDirection = normalize(direction + turn);
  return RingedRay(
    toBodyPoint(space, sampleOrigin) * space.scale,
    toBodyDirection(space, sampleDirection)
  );
}

// The premultiplied color and the coverage of body at pixel, along the ray from
// origin in direction.
vec4 shadeRinged(Body body, vec2 pixel, vec3 origin, vec3 direction) {
  Ringed ringed = ringedLook(body.look);
  BodySpace space = bodySpace(body, ringedRadius);
  vec3 bodyOrigin = toBodyPoint(space, origin) * space.scale;
  vec3 bodyDirection = toBodyDirection(space, direction);
  BodyLight light = lightOn(body, space);
  vec3 centerRay = rayThrough(pixel);
  // The rings are shaded once for the pixel, averaged over it, and the
  // samples smooth only the edges of the planet and of what hides the
  // rings.
  //
  // How much the ring radius changes over a drawn pixel, measured on the
  // sample rays, as fwidth would. Each pair of opposite samples is
  // sqrt(10) / 4 drawn pixels apart, and the two pairs are at right angles.
  // The loops make each sample's ray again rather than keep it in an array,
  // because Direct3D compiles an array that a loop indexes slowly.
  float across1 = 0.0;
  float across2 = 0.0;
  for (int i = 0; i < 4; i++) {
    RingedRay ray = ringedSample(space, i, pixel, origin, direction, centerRay);
    float radius = ringPlaneRadius(ray.origin, ray.direction);
    float part = i == 0 || i == 2 ? radius : -radius;
    across1 += i < 2 ? part : 0.0;
    across2 += i < 2 ? 0.0 : part;
  }
  float footprint =
    max(length(vec2(across1, across2)) * 4.0 / sqrt(10.0), 1e-4);
  vec4 ring =
    ringsAlong(ringed, bodyOrigin, bodyDirection, light.hole, footprint);
  vec4 c = vec4(0.0);
  // In a loop, so the shading is compiled once.
  for (int i = 0; i < 4; i++) {
    RingedRay ray = ringedSample(space, i, pixel, origin, direction, centerRay);
    c += ringedRay(ringed, ray.origin, ray.direction, light, ring);
  }
  c /= 4.0;
  // The color is premultiplied, so a channel below 0 would darken what
  // shows behind the rings.
  return vec4(max(ringedPostProcess(c.rgb), 0.0), c.a);
}
