// The hash functions: "Hash without Sine" by Dave Hoskins
// https://www.shadertoy.com/view/4djSRW
// License: MIT. The full license text is in LICENSES/hash-without-sine.txt.

// The hashes of the sky's noise, puffs and stars. Each gives random numbers
// from 0 to 1 for a point, and points next to each other give numbers that
// are not alike. They use only multiplies, adds and fract, not sin, so that
// each GPU gives the same numbers.

float hash11(float p) {
  p = fract(p * .1031);
  p *= p + 33.33;
  p *= p + p;
  return fract(p);
}

vec3 hash33(vec3 p3) {
  p3 = fract(p3 * vec3(.1031, .1030, .0973));
  p3 += dot(p3, p3.yxz + 33.33);
  return fract((p3.xxy + p3.yxx) * p3.zyx);
}

vec4 hash44(vec4 p4) {
  p4 = fract(p4 * vec4(.1031, .1030, .0973, .1099));
  p4 += dot(p4, p4.wzxy + 33.33);
  return fract((p4.xxyz + p4.yzzw) * p4.zywx);
}
