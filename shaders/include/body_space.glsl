// A body and the space that it is shaded in.

// A struct, because an array cannot be a function argument.
struct Look {
  vec4 element0;
  vec4 element1;
  vec4 element2;
  vec4 element3;
  vec4 element4;
  vec4 element5;
  vec4 element6;
  vec4 element7;
  vec4 element8;
  vec4 element9;
  vec4 element10;
  vec4 element11;
};

struct Body {
  // The center in xyz and the radius in w.
  vec4 sphere;
  vec3 axis;
  // The position in xyz and the strength in w.
  vec4 mainLight;
  float nightSideReach;
  float fillLightStrength;
  Look look;
};

Body drawnBody() {
  return Body(
    uBody,
    uSpinAxis,
    uMainLight,
    uNightSideReach,
    uFillLightStrength,
    Look(
      uLook[0],
      uLook[1],
      uLook[2],
      uLook[3],
      uLook[4],
      uLook[5],
      uLook[6],
      uLook[7],
      uLook[8],
      uLook[9],
      uLook[10],
      uLook[11]
    )
  );
}

// A body's own space, which the planets are shaded in: its center at 0, its
// axis along y, and scale units for each world unit.
struct BodySpace {
  vec3 center;
  vec3 x;
  vec3 y;
  vec3 z;
  float scale;
};

BodySpace bodySpace(Body body, float unitsPerRadius) {
  vec3 axis = body.axis;
  vec3 other = abs(axis.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
  vec3 x = normalize(cross(axis, other));
  return BodySpace(
    body.sphere.xyz,
    x,
    axis,
    cross(x, axis),
    unitsPerRadius / body.sphere.w
  );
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

BodyLight lightOn(Body body, BodySpace space) {
  return BodyLight(
    toBodyPoint(space, vec3(0.0)) * space.scale,
    toBodyPoint(space, body.mainLight.xyz) * space.scale,
    body.mainLight.w,
    body.nightSideReach,
    toBodyDirection(space, uToFillLight),
    body.fillLightStrength
  );
}
