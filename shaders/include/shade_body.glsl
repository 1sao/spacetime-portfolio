// The color of a body where a ray meets it, for scene.frag.

// A body's own space, which the planets are shaded in: its center at 0, its
// axis along y, and scale units for each world unit.
struct BodySpace {
  vec3 center;
  vec3 x;
  vec3 y;
  vec3 z;
  float scale;
};

BodySpace bodySpace(vec4 body, vec3 axis, float unitsPerRadius) {
  vec3 other = abs(axis.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
  vec3 x = normalize(cross(axis, other));
  return BodySpace(body.xyz, x, axis, cross(x, axis), unitsPerRadius / body.w);
}

vec3 toBodyDirection(BodySpace space, vec3 direction) {
  return vec3(
    dot(direction, space.x),
    dot(direction, space.y),
    dot(direction, space.z)
  );
}

vec3 toBodyPoint(BodySpace space, vec3 point) {
  return toBodyDirection(space, point - space.center);
}

BodyLight lightIn(
  BodySpace space,
  vec4 mainLight,
  float nightSideReach,
  float fillLightStrength
) {
  return BodyLight(
    toBodyPoint(space, vec3(0.0)) * space.scale,
    toBodyPoint(space, mainLight.xyz) * space.scale,
    mainLight.w,
    nightSideReach,
    toBodyDirection(space, uToFillLight),
    fillLightStrength
  );
}

// The premultiplied color and the coverage of the body in slot at pixel,
// along the ray from origin in direction. maxDistance is where that ray
// meets the body behind it, or noHit.
vec4 shadeBody(
  int slot,
  vec2 pixel,
  vec3 origin,
  vec3 direction,
  float maxDistance
) {
  vec4 body;
  vec4 info;
  vec4 mainLight;
  float nightSideReach;
  float fillLightStrength;
  vec4 look[lookSize];
  for (int i = 0; i < lookSize; i++) {
    if (slot == 0) {
      look[i] = uLook0[i];
    } else if (slot == 1) {
      look[i] = uLook1[i];
    } else if (slot == 2) {
      look[i] = uLook2[i];
    } else {
      look[i] = uLook3[i];
    }
  }
  if (slot == 0) {
    body = uBody0;
    info = uSlot0;
    mainLight = uMainLight0;
    nightSideReach = uNightSideReaches.x;
    fillLightStrength = uFillLightStrengths.x;
  } else if (slot == 1) {
    body = uBody1;
    info = uSlot1;
    mainLight = uMainLight1;
    nightSideReach = uNightSideReaches.y;
    fillLightStrength = uFillLightStrengths.y;
  } else if (slot == 2) {
    body = uBody2;
    info = uSlot2;
    mainLight = uMainLight2;
    nightSideReach = uNightSideReaches.z;
    fillLightStrength = uFillLightStrengths.z;
  } else {
    body = uBody3;
    info = uSlot3;
    mainLight = uMainLight3;
    nightSideReach = uNightSideReaches.w;
    fillLightStrength = uFillLightStrengths.w;
  }

  float kind = info.w;
  if (uPlaceholders > 0.5 || kind == flatKind) return vec4(look[0].rgb, 1.0);

  // The elements of each kind of look, as SceneShader sets them. Arrays
  // cannot be function arguments here.
  if (kind == keplerKind) {
    Kepler kepler = Kepler(
      look[0].rgb,
      look[1].rgb,
      look[2].rgb,
      look[3].rgb,
      look[4].rgb,
      look[0].w,
      look[1].w,
      look[5].rgb,
      look[6].rgb,
      look[7].rgb,
      look[8].xy,
      look[8].z,
      look[8].w
    );
    BodySpace space = bodySpace(body, info.xyz, 1.0);
    return keplerRay(
      kepler,
      toBodyPoint(space, origin) * space.scale,
      toBodyDirection(space, direction),
      lightIn(space, mainLight, nightSideReach, fillLightStrength)
    );
  }

  BodySpace space = bodySpace(body, info.xyz, ringedRadius);
  Ringed ringed = Ringed(
    look[0].rgb,
    look[1].rgb,
    look[2].rgb,
    look[3].rgb,
    look[4],
    look[5].rgb,
    look[6].rgb,
    look[7].rgb,
    look[8].rgb,
    look[ringLayoutElement] * ringedRadius,
    look[10],
    look[0].w
  );
  vec3 bodyOrigin = toBodyPoint(space, origin) * space.scale;
  vec3 bodyDirection = toBodyDirection(space, direction);
  BodyLight light = lightIn(
    space,
    mainLight,
    nightSideReach,
    fillLightStrength
  );
  float maxBodyDistance = maxDistance * space.scale;
  bool isSmooth = isRingedSmooth(
    ringed,
    bodyOrigin,
    bodyDirection,
    1.0 / (uFocalLength * uPixelRatio)
  );
  // Four samples in a rotated grid, in drawn pixels. In a loop, so the
  // shading is compiled once, and neighboring pixels, which a GPU runs in
  // lockstep, run the same code. Each sample's ray turns from direction as
  // the camera's ray through it turns from the pixel's.
  float samples = isSmooth ? 1.0 : 4.0;
  vec2 offset1 = vec2(1.0, 3.0) / 8.0 / uPixelRatio;
  vec2 offset2 = vec2(-3.0, 1.0) / 8.0 / uPixelRatio;
  vec3 centerRay = rayThrough(pixel);
  vec3 sampleOrigins[4];
  vec3 sampleDirections[4];
  for (int i = 0; i < 4; i++) {
    vec2 offset = isSmooth
      ? vec2(0.0)
      : i == 0
        ? offset1
        : i == 1
          ? -offset1
          : i == 2
            ? offset2
            : -offset2;
    // Past the hole, origin is where the ray leaves the lensing sphere,
    // and it moves with the turn as a neighboring pixel's would.
    vec3 turn = rayThrough(pixel + offset) - centerRay;
    vec3 sampleOrigin = origin + turn * length(origin - uCamera);
    vec3 sampleDirection = normalize(direction + turn);
    sampleOrigins[i] = toBodyPoint(space, sampleOrigin) * space.scale;
    sampleDirections[i] = toBodyDirection(space, sampleDirection);
  }
  // The rings are shaded once for the pixel, averaged over it, and the
  // samples smooth only the edges of the planet and of what hides the
  // rings.
  vec4 ring = vec4(0.0);
  if (!isSmooth) {
    // How much the ring radius changes over a drawn pixel, measured on
    // the sample rays, as fwidth would. Each pair of opposite samples is
    // sqrt(10) / 4 drawn pixels apart, and the two pairs are at right
    // angles.
    float across1 = ringPlaneRadius(sampleOrigins[0], sampleDirections[0]) -
      ringPlaneRadius(sampleOrigins[1], sampleDirections[1]);
    float across2 = ringPlaneRadius(sampleOrigins[2], sampleDirections[2]) -
      ringPlaneRadius(sampleOrigins[3], sampleDirections[3]);
    float footprint =
      max(length(vec2(across1, across2)) * 4.0 / sqrt(10.0), 1e-4);
    ring = ringsAlong(ringed, bodyOrigin, bodyDirection, light.hole, footprint);
  }
  vec4 c = vec4(0.0);
  for (int i = 0; i < 4; i++) {
    if (float(i) >= samples) break;
    c += ringedRay(
      ringed,
      sampleOrigins[i],
      sampleDirections[i],
      light,
      maxBodyDistance,
      ring
    );
  }
  c /= samples;
  // The color is premultiplied, so a channel below 0 would darken what
  // shows behind the rings.
  return vec4(max(ringedPostProcess(c.rgb), 0.0), c.a);
}
