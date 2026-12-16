// Kepler 256o by otaviogood
// https://www.shadertoy.com/view/XsjGRd
// License: CC0
//
// Changed for this project: only the planet, its atmosphere's glow and the
// light's glare through it, as a function of a ray in the planet's own
// space. Lit by BodyLight instead of the two moving suns. The
// textures are read at the longitude and the height along the axis, so the
// planet can be seen from every side, and they are procedural
// (kepler_textures.frag).

// An Earth-like planet. KeplerLook in lib/space/system/body_look.dart holds the
// look's values.
//
// The planet's space: the planet's center is at 0, its radius is 1, and y
// is its axis.

struct Kepler {
  vec3 air;
  vec3 greenLand;
  vec3 dryLand;
  vec3 ice;
  vec3 clouds;
  float seaLevel;
  float dryness;
  vec3 glint;
  vec3 oceanReflection;
  vec3 glare;
  vec2 seed;
  // How far the planet has turned, in texture units: 4 is a turn.
  float spin;
  // How far the clouds have moved, in texture units.
  float cloudShift;
};

// The edge of the atmosphere's glow, in planet radii.
const float keplerGlowRadius = 1.05;

const float keplerPi = 3.14159265;

// The square root at the end of keplerRay makes dim light brighter, so a Kepler
// planet needs less fill light than a ringed one.
const float keplerFillLightScale = 0.1;

uniform sampler2D uSurface;
uniform sampler2D uNoise;
uniform sampler2D uDetail;

// The texels across uSurface, uNoise and uDetail, each with its border of
// one texel on each side (kepler_textures.frag).
uniform vec3 uTextureSizes;

// With flat colors (uDrawnShading.y), x: how thick each cloud is. y: the least
// cover of the sharp scene's clouds where a cloud shows.
uniform vec2 uDrawnClouds;

// The point of a texture of size texels for uv, inside its border.
vec2 insideBorder(vec2 uv, float size) {
  return (fract(uv) * (size - 2.0) + 1.0) / size;
}

vec4 surface(vec2 uv) {
  return texture(uSurface, insideBorder(uv, uTextureSizes.x));
}

vec4 noise(vec2 uv) {
  return texture(uNoise, insideBorder(uv, uTextureSizes.y));
}

vec4 detail(vec2 uv) {
  return texture(uDetail, insideBorder(uv, uTextureSizes.z));
}

float saturate(float a) {
  return clamp(a, 0.0, 1.0);
}

// The light reflected on the oceans.
vec3 oceanGlint(Kepler look, vec3 direction, vec3 toLight) {
  float intensity = 1.0 - (dot(direction, toLight) * 0.5 + 0.5);
  intensity = min(0.2 / intensity, 40000.0);
  return look.oceanReflection * intensity;
}

// Where the line through origin along direction meets the sphere at the
// center: entry and exit, or the nearest point twice if it misses. Gives 1
// on a hit, and the distance of the line from the sphere's surface.
float keplerSphere(
  float radius,
  vec3 origin,
  vec3 direction,
  out vec3 entry,
  out vec3 exit,
  out float distanceFromSphere
) {
  vec3 nearestPoint = origin - direction * dot(direction, origin);
  float distance = length(nearestPoint);
  float halfChord = sqrt(max(radius * radius - distance * distance, 0.0));
  entry = nearestPoint - direction * halfChord;
  exit = nearestPoint + direction * halfChord;
  distanceFromSphere = distance - radius;
  return distance <= radius ? 1.0 : 0.0;
}

vec2 spiral(vec2 uv, float blurriness) {
  vec2 cell = fract(uv * 2.0);
  vec2 delta = cell - 0.5;
  float distance = length(delta);
  vec2 offset = vec2(delta.y, -delta.x);
  float blend = pow(clamp((0.5 - distance) * 2.0, 0.0, 1.0), 1.5);
  return uv + offset * blend * 1.1 * blurriness;
}

// How high the land is at polar: 0 for the sea, 1 for land.
float landShape(Kepler look, vec2 polar) {
  return smoothstep(-0.02, 0.02, surface(polar * 0.25).g - look.seaLevel);
}

// The premultiplied color and the coverage along the ray from origin along
// direction, of length 1. The glow around the planet adds light, with a
// coverage of 0.
vec4 keplerRay(Kepler look, vec3 origin, vec3 direction, BodyLight light) {
  vec3 glowEntry;
  vec3 glowExit;
  vec3 entry;
  vec3 exit;
  float distanceFromSphere;
  float isGlowHit = keplerSphere(
    keplerGlowRadius,
    origin,
    direction,
    glowEntry,
    glowExit,
    distanceFromSphere
  );
  float isHit = keplerSphere(
    1.0,
    origin,
    direction,
    entry,
    exit,
    distanceFromSphere
  );
  if (distanceFromSphere >= keplerGlowRadius - 1.0) return vec4(0.0);

  // On a miss, entry is the nearest point of the ray to the planet.
  vec3 normal = normalize(entry);
  vec3 toHole = normalize(light.hole - entry);
  // The light is as bright as two suns.
  const float suns = 2.0;

  vec3 c = vec3(0.0);
  vec3 bumpedNormal = normal;
  vec3 glints = vec3(0.0);
  if (isHit > 0.0) {
    // The longitude, 4 texture units to a turn, and the height along the
    // axis.
    vec2 polar = vec2(
      atan(normal.z, normal.x) * 2.0 / keplerPi + look.spin,
      normal.y
    ) + look.seed;
    vec3 noiseValues = vec3(
      noise(polar * 2.0).x,
      noise(polar * 1.0).y,
      noise(polar * 4.0).z
    );
    // Read at one longitude: a turn of the planet is not a whole number of
    // turns of the texture at this scale.
    float blurriness = surface(vec2(look.seed.x, polar.y) * 0.03125 * 0.25).b;

    float tex = surface(polar).r;
    tex *= tex;
    float texFlip = surface(1.0 - polar * 0.5).r;
    texFlip *= texFlip;

    vec2 cloudPolar = spiral(polar, blurriness) + vec2(look.cloudShift, 0.0);
    float cloudTex = surface(cloudPolar).r;
    cloudTex *= cloudTex;
    float cloudTexFlip = surface(1.0 - cloudPolar * 0.5).r;
    cloudTexFlip *= cloudTexFlip;
    float cloudCover = pow(cloudTexFlip * cloudTex, 0.7);
    bool isFlat = uDrawnShading.y > 0.0;
    if (isFlat) {
      cloudCover = cloudCover > uDrawnClouds.y ? uDrawnClouds.x : 0.0;
    }

    // Thicker toward the edge.
    float airDensity = 1.45 + dot(normal, direction);
    vec3 cloudDensity = max(vec3(0.0), cloudCover * look.clouds);
    c = look.air * airDensity + cloudDensity;

    vec3 detailMap = min(detail(polar * 2.0).xyz, 0.25) * 4.0;
    float landHeight = surface(polar * 0.25).g - look.seaLevel;
    float land = pow(max(0.0, landHeight), 0.4) * 0.75;
    if (isFlat) {
      // Give the land one tone, and the dark patches a second one.
      land = landHeight > 0.0 ? 0.5 : 0.0;
      detailMap = detailMap.x < 0.7 ? vec3(0.6) : vec3(1.0);
    }
    float dryShare = max(0.0, land * blurriness * look.dryness);
    land *= detailMap.x;
    if (!isFlat) land = max(0.0, land - tex * 0.65);
    float iceFactor = normal.y * normal.y;
    vec3 mixedLand = (max(vec3(0.0), look.greenLand * land) +
      max(vec3(0.0), look.dryLand * dryShare)) * 0.5;
    mixedLand *= (detailMap.zyx + 2.0) * 0.333;
    vec3 finalLand = mix(mixedLand, look.ice * land, iceFactor);
    finalLand = mix(
      look.air * 0.05,
      finalLand,
      pow(min(1.0, max(0.0, -distanceFromSphere)), 0.2)
    );
    c += finalLand;

    float reflectionNoise = (noiseValues.x + noiseValues.y + noiseValues.z) *
      0.3333;
    bumpedNormal = normalize(
      normal + vec3(reflectionNoise * 0.05, tex * 0.1, texFlip * 0.1)
    );
    if (uDrawnShading.x > 0.0) {
      // Tilt the surface where the land rises or falls toward the light, so
      // that each continent has a lit edge and a shaded edge.
      vec3 toLight = normalize(light.mainLight - entry);
      vec3 along = toLight - normal * dot(toLight, normal);
      if (dot(along, along) > 1e-6) {
        along = normalize(along);
        // Turn the step along the surface into polar units: x has 4 units a
        // turn, and y is normal.y.
        float aroundAxis = max(length(normal.xz), 0.2);
        float eastward =
          (normal.x * along.z - normal.z * along.x) / aroundAxis;
        vec2 towardLight =
          vec2(eastward * 2.0 / keplerPi / aroundAxis, along.y) *
          uDrawnShading.w;
        float rise =
          landShape(look, polar + towardLight) - landShape(look, polar);
        bumpedNormal = normalize(bumpedNormal - uDrawnShading.x * rise * along);
      }
    }
    vec3 reflected = normalize(reflect(direction, bumpedNormal));
    reflectionNoise = reflectionNoise * 0.25 + 0.75;

    // Only where the hole is behind the planet.
    float glance = saturate(
      dot(reflected, toHole) * saturate(dot(toHole, direction) - 0.65)
    );
    float landMask = finalLand.x + finalLand.y * 1.5;
    glints = oceanGlint(look, reflected, toHole) *
      (1.0 - saturate(landMask * 3.5)) *
      (1.0 - cloudTex) *
      reflectionNoise;
    glints = mix(glints, look.glint, glance) * suns;
  }

  float outerGlow = pow(
    1.0 - clamp(distanceFromSphere * 20.0, 0.0, 1.0),
    5.2
  );
  c += (look.air + vec3(0.2)) * outerGlow * (1.0 - isHit);

  float lit = (mainDiffuse(light, entry, bumpedNormal) +
    fillDiffuse(light, bumpedNormal) * light.fillLightStrength *
      keplerFillLightScale) * suns;
  lit = steppedLight(lit, light.mainLightStrength * suns);
  float litByHole = saturate(dot(toHole, bumpedNormal)) * suns;
  // The small constant is the light of the stars.
  vec3 starlight = 0.001 + uAmbient;
  c *= lit * 0.75 * uLight + starlight;
  // The glints are reflections of the hole, so the main light is not used here.
  c += glints * (litByHole * 0.75 * uLight + starlight);
  float edgeness = max(1.0 - abs(dot(direction, normal)), 0.0);
  // Only the edge on the hole's side is bright. The change is gradual, so the
  // bright side does not jump when the hole passes behind the planet.
  float holeSide = smoothstep(-0.35, 0.35, dot(toHole, normal));
  float holeBehind = smoothstep(0.65, 0.95, dot(toHole, direction));
  c += isHit * uGlintRim * look.glint * uLight *
    (edgeness * edgeness * holeSide * holeBehind);
  c += isHit * uRim * uAmbient *
    pow(edgeness, 3.0);

  float scattering = isGlowHit == 1.0 ? distance(glowEntry, glowExit) : 0.0;
  scattering *= pow(saturate(dot(direction, toHole) - 0.96), 2.0);
  scattering *= isGlowHit * (1.0 - isHit) * outerGlow * suns;
  c += look.glare * scattering;

  return vec4(sqrt(c), isHit);
}
