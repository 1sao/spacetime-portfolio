// The hole's look. The disk and the contrast curve
// are from "Black Hole" by nethe550 (https://www.shadertoy.com/view/tXsGR2),
// MIT license.
//
// No loop that reads a texture is in an if, or in a function that is called in
// an if. On Direct3D, ANGLE (the browser's WebGL layer) would make every pixel
// run that if's code, also where its condition is false. A break, a continue
// and an early return are fine.

// The radius of the disk's outer edge. The disk turns by uDiskAngle.
uniform float uDiskOuter;
uniform float uDiskAngle;
// The hole's look (HoleLook in lib/scene/render/looks.dart).
uniform float uPull;
uniform vec3 uDiskInnerColor;
uniform vec3 uDiskOuterColor;
uniform float uDiskBrightness;
uniform vec3 uTint;
uniform vec3 uContrast;
// The disk's pattern, from hole_textures.frag. Include hole_path.glsl right
// after this file, so that its sampler comes next.
uniform sampler2D uDiskPattern;
// The extra power the disk's pattern is raised to, so that its bright parts
// are brighter and its dark parts darker.
const float diskPatternContrast = 0.5;
// The most light of the disk, in its brightest channel, that heldLight keeps
// as it is. Brighter light grows only by its logarithm.
const float maxLinearDiskLight = 0.5;
// How much of the glow takes the gas's pattern: 0 is none, 1 is all of it.
const float glowPatternShare = 0.3;

// The light that the march adds for each hole unit of path at r from the
// hole. The march adds light for each step of holeStep at the ray's speed,
// which grows as the ray falls: v^2 / 2 - pull / r stays the same.
float lightPerLength(float r, float sphere) {
  float pull = uPull / holeStep;
  float fall = 1.0 / max(r, holeHorizon) - 1.0 / sphere;
  float speed = sqrt(max(1.0 + 2.0 * pull * fall, 1.0));
  return 1.0 / (holeStep * speed);
}

// The disk's pattern at point, in hole units, as the disk turns: about 0.5
// on average, up to 1.
float diskPatternAt(vec3 point) {
  float angle = uDiskAngle - dot(point.xz, point.xz) * 0.6;
  float cosAngle = cos(angle);
  float sinAngle = sin(angle);
  vec2 patternPoint = vec2(
    -point.x * cosAngle + point.z * sinAngle,
    -point.x * sinAngle - point.z * cosAngle
  ) * 0.70710678118654752 * 0.5 + 0.5;
  float pattern = texture(uDiskPattern, patternPoint).x * 2.0;
  return pow(pattern, 1.0 + diskPatternContrast);
}

// The disk's light at point, in hole units: the torus's density times the
// pattern.
vec3 diskLightAt(vec3 point) {
  float across = length(point.xz);
  vec2 torus = vec2(across - torusCenter, point.y * diskFlattening);
  float density = smoothstep(0.0, 1.5, torusMinor - length(torus));
  float fromHorizon = length(point) - holeHorizon;
  float pattern = diskPatternAt(point);
  return max(
    vec3(0.0),
    mix(uDiskInnerColor, uDiskOuterColor, fromHorizon * fromHorizon) *
      pattern * density
  );
}

// glow with the pattern of the disk's gas behind the hole, by
// glowPatternShare, so that the glow shows the gas turn. across, direction
// and share are those of a HolePass (hole_pass.glsl), and edgeShare is the
// share at the shadow's edge. The shadow's edge reads the gas at the torus's
// center, and the glow farther out reads it farther out, so the gas's
// streaks run along the glow.
vec3 flowingGlow(
  vec3 glow,
  vec3 across,
  vec3 direction,
  float share,
  float edgeShare
) {
  float radius = torusCenter * (1.0 + 4.0 * (share / edgeShare - 1.0));
  vec3 gas = normalize(across + direction) * radius;
  float pattern = diskPatternAt(vec3(gas.x, 0.0, gas.z)) * 2.0;
  return glow * mix(1.0, pattern, glowPatternShare);
}

// The points along a piece that lightAlong reads the disk at.
const int diskPoints = 4;

// The hole's light along the straight piece from a to b, in hole units:
// the disk's. sphere is the lensing sphere's radius, in hole units.
vec3 lightAlong(vec3 a, vec3 b, float sphere) {
  vec3 light = vec3(0.0);
  vec3 piece = b - a;
  float len = length(piece);
  if (len <= 0.0) return light;
  float perLength = lightPerLength(length((a + b) * 0.5), sphere);

  // The disk: the part of the piece inside the disk's slab, averaged over
  // diskPoints points.
  float inside0 = 0.0;
  float inside1 = 1.0;
  if (abs(piece.y) > 1e-6) {
    float t1 = (-diskHalfThickness - a.y) / piece.y;
    float t2 = (diskHalfThickness - a.y) / piece.y;
    inside0 = max(0.0, min(t1, t2));
    inside1 = min(1.0, max(t1, t2));
  } else if (abs(a.y) > diskHalfThickness) {
    inside1 = 0.0;
  }
  float inside = max(inside1 - inside0, 0.0);
  vec3 diskStart = a + piece * inside0;
  vec3 diskEnd = a + piece * inside1;
  vec3 disk = vec3(0.0);
  // A loop, so Direct3D compiles one copy of diskLightAt. Not in an if (see
  // the top of this file).
  for (int i = 0; i < diskPoints; i++) {
    if (inside == 0.0) break;
    disk += diskLightAt(
      mix(diskStart, diskEnd, (float(i) + 0.5) / float(diskPoints))
    );
  }
  light += disk *
    (uDiskBrightness * perLength * len * inside / float(diskPoints));
  return light;
}

// The hole's light along the straight ray from origin along direction,
// from 0 to len, outside the lensing sphere. unit is world units per hole
// unit.
vec3 straightLight(
  vec3 origin,
  vec3 direction,
  float len,
  float unit,
  float sphere
) {
  vec3 light = vec3(0.0);
  // Only the part of the ray within the disk's reach.
  vec2 span = sphereSpan(origin, direction, vec3(0.0), uDiskOuter);
  float start = max(span.x, 0.0);
  float end = max(min(span.y, len), start);
  // Not in an if (see the top of this file).
  light += lightAlong(
    (origin + direction * start) / unit,
    (origin + direction * end) / unit,
    sphere
  );
  return light;
}

float brightestChannel(vec3 color) {
  return max(color.r, max(color.g, color.b));
}

// c with its light above maxLinearDiskLight grown only by its logarithm, so
// that the pattern of the brightest gas keeps its tones.
vec3 heldLight(vec3 c) {
  float brightest = brightestChannel(c);
  if (brightest <= maxLinearDiskLight) return c;
  return c *
    (maxLinearDiskLight * (1.0 + log(brightest / maxLinearDiskLight)) /
      brightest);
}

// nethe550's contrast curve and tint, for the hole's own light.
vec3 grade(vec3 c) {
  return pow(max(heldLight(c), vec3(0.0)), uContrast) * uTint;
}
