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
    look.element10.x / ringedRadius,
    look.element10.y / ringedRadius,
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

// The premultiplied color and the coverage of body at pixel, along the ray from
// origin in direction.
vec4 shadeRinged(Body body, vec2 pixel, vec3 origin, vec3 direction) {
  Ringed ringed = ringedLook(body.look);
  BodySpace space = bodySpace(body, ringedRadius);
  vec3 bodyOrigin = toBodyPoint(space, origin) * space.scale;
  vec3 bodyDirection = toBodyDirection(space, direction);
  BodyLight light = lightOn(body, space);
  // Measure how much the ring radius changes over an art pixel, from rays one
  // art pixel across and one down. Flutter's shaders have no fwidth, which
  // would give this directly. Turn each ray as the camera's ray turns from the
  // pixel to the next one.
  vec3 centerRay = rayThrough(pixel);
  float center = ringPlaneRadius(bodyOrigin, bodyDirection);
  vec2 changes = vec2(0.0);
  for (int i = 0; i < 2; i++) {
    vec2 offset = (i == 0 ? vec2(1.0, 0.0) : vec2(0.0, 1.0)) / uScale;
    // Past the hole, origin is where the ray leaves the lensing sphere,
    // and it moves with the turn as a neighboring pixel's would.
    vec3 turn = rayThrough(pixel + offset) - centerRay;
    vec3 nextOrigin = origin + turn * length(origin - uCamera);
    vec3 nextDirection = normalize(direction + turn);
    changes[i] = ringPlaneRadius(
      toBodyPoint(space, nextOrigin) * space.scale,
      toBodyDirection(space, nextDirection)
    ) - center;
  }
  float footprint = max(length(changes), 1e-4);
  RingHit ring =
    ringsAlong(ringed, bodyOrigin, bodyDirection, light.hole, footprint);
  vec4 c = ringedRay(ringed, bodyOrigin, bodyDirection, light, ring);
  // The color is premultiplied, so a channel below 0 would darken what
  // shows behind the rings.
  return vec4(max(ringedPostProcess(c.rgb), 0.0), c.a);
}
