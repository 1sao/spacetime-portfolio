// How the bodies are lit.

// The color of the main light and the fill light.
uniform vec3 uLight;
// The light on every side of a body, and how much brighter it is at the edge.
uniform vec3 uAmbient;
uniform float uRim;
// How bright the edge of a Kepler planet is when the hole is behind it.
uniform float uGlintRim;
// The body's main light (see lib/scene/render/bodies/body_light.dart): its
// position in xyz and its strength in w.
uniform vec4 uMainLight;
// How far the main light wraps around to the night side, and how bright the
// fill light is.
uniform float uNightSideReach;
uniform float uFillLightStrength;
// The direction to the fill light, of length 1.
uniform vec3 uToFillLight;
// The shading of pixel art, 0 in each part for the sharp scene. x: how much
// the edges of a Kepler planet's land tilt the surface toward or away from the
// light. y: 1 for flat colors. z: how far toward the light the edges are read,
// in planet radii.
uniform vec3 uDrawnShading;

// The light on a body. hole and mainLight are positions in the body's space,
// and toFillLight is a direction in it.
struct BodyLight {
  vec3 hole;
  vec3 mainLight;
  float mainLightStrength;
  float nightSideReach;
  vec3 toFillLight;
  float fillLightStrength;
};

// How bright the main light is on the surface at point. It fades out across
// the edge of the night side. nightSideReach is how wide that fade is.
float mainDiffuse(BodyLight light, vec3 point, vec3 normal) {
  float cosine = dot(normalize(light.mainLight - point), normal);
  float nightSideReach = light.nightSideReach;
  // If nightSideReach is 0, the code below would divide 0 by 0.
  if (cosine >= nightSideReach || nightSideReach <= 0.0) {
    return max(cosine, 0.0) * light.mainLightStrength;
  }
  float fade = max(cosine + nightSideReach, 0.0);
  return fade * fade / (4.0 * nightSideReach) * light.mainLightStrength;
}

float fillDiffuse(BodyLight light, vec3 normal) {
  return max(dot(light.toFillLight, normal), 0.0);
}
