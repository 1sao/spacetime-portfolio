// The hole's look and its path table. The disk, the jets and the contrast curve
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
uniform vec3 uJetColor;
uniform float uJetBrightness;
uniform float uJetLength;
uniform vec3 uGlowColor;
uniform vec3 uTint;
uniform vec3 uContrast;
// The disk's pattern and the path table, from hole_textures.frag.
uniform sampler2D uDiskPattern;
uniform sampler2D uPath;

// asinh(x), which this GLSL lacks.
float inverseSinh(float x) {
  float size = abs(x);
  return sign(x) * log(size + sqrt(size * size + 1.0));
}

// A value of the path table (hole.glsl) at impact parameter share, b over
// the lensing sphere's radius, from 0 to 1.
float pathValue(float share, float row) {
  vec4 texel = texture(uPath, vec2(share, (row + 0.5) / pathRows));
  return texel.r + (texel.g - 0.5) / 255.0;
}

// The light that the march adds for each hole unit of path at r from the
// hole. The march adds light for each step of holeStep at the ray's speed,
// which grows as the ray falls: v^2 / 2 - pull / r stays the same.
float lightPerLength(float r, float sphere) {
  float pull = uPull / holeStep;
  float fall = 1.0 / max(r, holeHorizon) - 1.0 / sphere;
  float speed = sqrt(max(1.0 + 2.0 * pull * fall, 1.0));
  return 1.0 / (holeStep * speed);
}

// The jets' light along the straight piece from a to b, in hole units.
// sphere is the lensing sphere's radius, in hole units.
vec3 jetLight(vec3 a, vec3 b, float sphere) {
  vec3 piece = b - a;
  float len = length(piece);
  if (len <= 0.0) return vec3(0.0);
  vec3 direction = piece / len;
  float aa = dot(direction.xz, direction.xz);
  float bb = 2.0 * dot(a.xz, direction.xz);
  // Most of the light comes from the piece's point nearest the jets' axis,
  // so the jets' width and fade are taken there.
  float alongToAxis = aa < 1e-6 ? 0.5 * len : clamp(-bb / (2.0 * aa), 0.0, len);
  vec3 nearAxis = a + direction * alongToAxis;
  float r = length(nearAxis);
  float jetPulse = sin(uDiskAngle * 20.0) * 0.5 + 0.5;
  float spread = abs(nearAxis.y * nearAxis.y * (0.00625 + jetPulse * 0.0125));
  // The integral of 1 / sqrt(d^2 + spread^2) along the piece, where d is
  // the distance from the jets' axis, in closed form.
  float cc = dot(a.xz, a.xz) + spread * spread + 4e-4;
  float jets;
  if (aa < 1e-6) {
    jets = len * inversesqrt(cc);
  } else {
    float scale = inversesqrt(max(4.0 * aa * cc - bb * bb, 1e-12));
    jets = (inverseSinh((2.0 * aa * len + bb) * scale) -
      inverseSinh(bb * scale)) * inversesqrt(aa);
  }
  float jetLength = uJetLength / holeUnit(uDiskOuter);
  float jetFade = smoothstep(0.0, 1.0, r - holeHorizon) *
    smoothstep(jetLength, 0.5 * jetLength, r);
  return uJetColor *
    (jets * uJetBrightness * jetFade * lightPerLength(r, sphere));
}

// The disk's light at point, in hole units: the torus's density times the
// pattern.
vec3 diskLightAt(vec3 point) {
  float across = length(point.xz);
  vec2 torus = vec2(across - torusCenter, point.y * diskFlattening);
  float density = smoothstep(0.0, 1.5, torusMinor - length(torus));
  float fromHorizon = length(point) - holeHorizon;
  float angle = uDiskAngle - dot(point.xz, point.xz) * 0.6;
  float cosAngle = cos(angle);
  float sinAngle = sin(angle);
  vec2 patternPoint = vec2(
    -point.x * cosAngle + point.z * sinAngle,
    -point.x * sinAngle - point.z * cosAngle
  ) * 0.70710678118654752 * 0.5 + 0.5;
  float pattern = texture(uDiskPattern, patternPoint).x * 2.0;
  return max(
    vec3(0.0),
    mix(uDiskInnerColor, uDiskOuterColor, fromHorizon * fromHorizon) *
      pattern * density
  );
}

// The points along a piece that lightAlong reads the disk at.
const int diskPoints = 4;

// The hole's light along the straight piece from a to b, in hole units:
// the disk's, and with withJets the jets'. sphere is the lensing sphere's
// radius, in hole units.
vec3 lightAlong(
  vec3 a,
  vec3 b,
  float sphere,
  bool withJets
) {
  vec3 light = vec3(0.0);
  vec3 piece = b - a;
  float len = length(piece);
  if (len <= 0.0) return light;
  float perLength = lightPerLength(length((a + b) * 0.5), sphere);
  if (withJets) light += jetLight(a, b, sphere);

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
    sphere,
    false
  );
  // The jets, in a piece on each side of the ray's point nearest the hole,
  // because jetLight takes their width and fade at one point of a piece. A
  // bent ray's straight parts end at the lensing sphere, so each is one
  // piece. Without this, the jets change at the sphere's edge.
  span = sphereSpan(origin, direction, vec3(0.0), uJetLength);
  start = max(span.x, 0.0);
  end = min(span.y, len);
  if (end > start) {
    float nearest = clamp(-dot(origin, direction), start, end);
    // A loop, so Direct3D compiles one copy of jetLight.
    for (int k = 0; k < 2; k++) {
      float from = k == 0 ? start : nearest;
      float to = k == 0 ? nearest : end;
      light += jetLight(
        (origin + direction * from) / unit,
        (origin + direction * to) / unit,
        sphere
      );
    }
  }
  return light;
}

// nethe550's contrast curve and tint, for the hole's own light.
vec3 grade(vec3 c) {
  return pow(max(c, vec3(0.0)), uContrast) * uTint;
}
