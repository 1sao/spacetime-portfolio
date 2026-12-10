// A body with the look of a Kepler planet (planet_kepler.glsl): where a ray
// meets it, and its color there.

// body_uniforms.dart sets the elements.
Kepler keplerLook(Look look) {
  return Kepler(
    look.element0.rgb,
    look.element1.rgb,
    look.element2.rgb,
    look.element3.rgb,
    look.element4.rgb,
    look.element0.w,
    look.element1.w,
    look.element5.rgb,
    look.element6.rgb,
    look.element7.rgb,
    look.element8.xy,
    look.element8.z,
    look.element8.w
  );
}

// How far the ray from origin along direction travels before it meets the
// planet's glow, or noHit.
float distanceToKepler(vec3 origin, vec3 direction, vec4 sphere) {
  return distanceToSphere(
    origin,
    direction,
    vec4(sphere.xyz, sphere.w * keplerGlowRadius)
  );
}

// The premultiplied color and the coverage of body along the ray from origin
// in direction.
vec4 shadeKepler(Body body, vec3 origin, vec3 direction) {
  BodySpace space = bodySpace(body, 1.0);
  return keplerRay(
    keplerLook(body.look),
    toBodyPoint(space, origin) * space.scale,
    toBodyDirection(space, direction),
    lightOn(body, space)
  );
}
