#version 460 core
// The hash function: "Hash without Sine" by Dave Hoskins
// https://www.shadertoy.com/view/4djSRW
// License: MIT. The full license text is in LICENSES/hash-without-sine.txt.

// The gas flows that gas_flow.glsl reads, baked once at load by
// lib/scene/render/bodies/gas_textures.dart. uFlow 0 is the streaks, and
// uFlow 1 is the vortices.
//
// A texture covers the whole planet: longitude along x, latitude along y. It
// has a border of one texel on the left and right, copied from the opposite
// edge, so that bilinear filtering wraps (Flutter's samplers clamp).
//
// uKind 0 is the pattern. For each texel, the shader follows the gas back along
// the flow to where it came from. Red is how far along the planet's axis that
// is, and green is a shade from there. 0.5 is no shift, or no change in
// brightness.
//
// uKind 1 is the velocity along the planet's x, y and z. 0.5 is no movement.

#include <flutter/runtime_effect.glsl>

// The texels across, with the border, and down.
uniform vec2 uResolution;
uniform float uFlow;
uniform float uKind;

out vec4 fragColor;

const float pi = 3.14159265;
// How much larger the flow's shapes are than the GasFlow values give, so that
// each shape covers more art pixels.
const float shapeScale = 2.0;
const int flowSteps = 24;
// The pattern's samples across and down each texel. Its finest shapes are
// smaller than a texel, so a texel holds their average.
const int patternSamples = 4;

// Lengths are in planet radii.
struct GasFlow {
  // The noise cells per planet radius along each axis. More along y stretches
  // the flow along the bands.
  vec3 frequency;
  // How long each step back along the flow is. Gas at a speed of 1 flows this
  // far.
  float stepTime;
  // How fast the winds blow along the bands. They change direction every
  // pi / jetFrequency along the planet's axis.
  float jetSpeed;
  float jetFrequency;
  // The longest shift that the pattern can hold. A longer one is cut to this.
  float maxShift;
  vec3 shadeFrequency;
  // The highest speed along each axis that the velocity texture can hold. A
  // higher one is cut to this.
  float maxSpeed;
};

const GasFlow streaks = GasFlow(
  vec3(2.5, 8.0, 2.5), 0.0024, 1.0, 14.0, 0.17, vec3(3.0, 20.0, 3.0), 12.0
);
const GasFlow vortices = GasFlow(
  vec3(2.2, 2.7, 2.2), 0.009, 0.6, 9.0, 0.4, vec3(3.0, 7.0, 3.0), 6.0
);

// Dave Hoskins, "Hash without Sine".
vec3 hash33(vec3 p3) {
  p3 = fract(p3 * vec3(.1031, .1030, .0973));
  p3 += dot(p3, p3.yxz + 33.33);
  return fract((p3.xxy + p3.yxx) * p3.zyx);
}

// A corner of a noise cell: its slope in yzw, and in x how high that slope is
// at offset from the corner.
vec4 cornerSlope(vec3 corner, vec3 offset) {
  vec3 slope = hash33(corner) * 2.0 - 1.0;
  return vec4(dot(slope, offset), slope);
}

// Smooth noise at point in x, around 0, and its slope in yzw.
vec4 noise(vec3 point) {
  vec3 i = floor(point);
  vec3 f = point - i;
  vec3 fade = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
  vec3 fadeSlope = 30.0 * f * f * (f * (f - 2.0) + 1.0);
  // The cell's corners: x counts first, then y, then z. In a loop, because
  // Direct3D compiles a copy of cornerSlope for each call.
  vec4 corners[8];
  for (int corner = 0; corner < 8; corner++) {
    float index = float(corner);
    vec3 offset = vec3(
      mod(index, 2.0),
      mod(floor(index / 2.0), 2.0),
      floor(index / 4.0)
    );
    corners[corner] = cornerSlope(i + offset, f - offset);
  }
  vec4 n000 = corners[0];
  vec4 n100 = corners[1];
  vec4 n010 = corners[2];
  vec4 n110 = corners[3];
  vec4 n001 = corners[4];
  vec4 n101 = corners[5];
  vec4 n011 = corners[6];
  vec4 n111 = corners[7];
  // The cell's four edges along x.
  vec4 n00 = mix(n000, n100, fade.x);
  vec4 n10 = mix(n010, n110, fade.x);
  vec4 n01 = mix(n001, n101, fade.x);
  vec4 n11 = mix(n011, n111, fade.x);
  vec4 result = mix(mix(n00, n10, fade.y), mix(n01, n11, fade.y), fade.z);
  float acrossX = mix(
    mix(n100.x - n000.x, n110.x - n010.x, fade.y),
    mix(n101.x - n001.x, n111.x - n011.x, fade.y),
    fade.z
  );
  float acrossY = mix(n10.x - n00.x, n11.x - n01.x, fade.z);
  float acrossZ = mix(n01.x - n00.x, n11.x - n10.x, fade.y);
  result.yzw += fadeSlope * vec3(acrossX, acrossY, acrossZ);
  return result;
}

// The gas's velocity at point, of length 1 from the planet's center. The gas
// flows around the hills of the noise, so it never piles up.
vec3 velocityAt(GasFlow flow, vec3 point) {
  vec3 slope = vec3(0.0);
  vec3 frequency = flow.frequency;
  float amplitude = 1.0;
  for (int octave = 0; octave < 3; octave++) {
    slope += amplitude * frequency * noise(point * frequency + 17.0).yzw;
    frequency *= 2.0;
    amplitude *= 0.2;
  }
  vec3 jet = cross(vec3(0.0, 1.0, 0.0), point) *
    sin(point.y * flow.jetFrequency) * flow.jetSpeed;
  return cross(point, slope) + jet;
}

// Below 0 is darker gas, and above 0 is lighter.
float shadeAt(GasFlow flow, vec3 point) {
  vec3 p = point * flow.shadeFrequency;
  float shade = 0.0;
  float amplitude = 1.0;
  for (int octave = 0; octave < 4; octave++) {
    shade += amplitude * noise(p).x;
    p *= 2.0;
    amplitude *= 0.5;
  }
  return shade;
}

void main() {
  GasFlow flow = uFlow < 0.5 ? streaks : vortices;
  flow.frequency /= shapeScale;
  flow.shadeFrequency /= shapeScale;
  flow.stepTime *= shapeScale;

  int samples = uKind > 0.5 ? 1 : patternSamples;
  vec2 pattern = vec2(0.0);
  vec3 velocity = vec3(0.0);
  for (int index = 0; index < patternSamples * patternSamples; index++) {
    if (index >= samples * samples) break;
    // Where in the texel this sample is, from -0.5 to 0.5 each way.
    float across = mod(float(index), float(samples));
    float down = floor(float(index) / float(samples));
    vec2 offset = (vec2(across, down) + 0.5) / float(samples) - 0.5;
    vec2 texel = FlutterFragCoord().xy + offset;
    float longitude = (texel.x - 1.0) / (uResolution.x - 2.0) * 2.0 * pi;
    float latitude = (texel.y / uResolution.y - 0.5) * pi;
    vec3 point = vec3(
      sin(longitude) * cos(latitude),
      sin(latitude),
      cos(longitude) * cos(latitude)
    );

    // Where the gas at point came from. One call of velocityAt for both
    // kinds, because Direct3D compiles a copy of it for each call.
    vec3 origin = point;
    for (int i = 0; i < flowSteps; i++) {
      velocity = velocityAt(flow, origin);
      if (uKind > 0.5) break;
      origin = normalize(origin - velocity * flow.stepTime);
    }
    float shift = clamp((origin.y - point.y) / flow.maxShift, -1.0, 1.0);
    pattern += vec2(shift, shadeAt(flow, origin));
  }
  if (uKind > 0.5) {
    vec3 stored = clamp(velocity / flow.maxSpeed, -1.0, 1.0);
    fragColor = vec4(stored * 0.5 + 0.5, 1.0);
    return;
  }
  pattern /= float(samples * samples);
  fragColor = vec4(pattern * 0.5 + 0.5, 0.5, 1.0);
}
