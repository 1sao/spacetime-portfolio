// How the gas of a ringed planet moves. GasFlow and Turbulence in
// lib/space/system/turbulence.dart hold its values, and gas_textures.frag bakes
// the textures.

// The textures of the look's flow: streaks or vortices.
uniform sampler2D uGasPattern;
uniform sampler2D uGasVelocity;

// The texels across a pattern and a velocity texture, each with its border of
// one texel on the left and right.
uniform vec2 uGasTextureWidths;

const float gasPi = 3.14159265;

struct Gas {
  // In planet radii.
  float maxBandShift;
  float contrast;
  // In planet radii.
  float maxFlowLength;
  // How far the planet has turned, in turns.
  float spin;
  // How far the flow is through its cycle, from 0 to 1.
  float flowPhase;
};

// The gas at one point, both from -1 to 1: how far it has moved along the
// planet's axis, and how much lighter or darker it is.
struct GasPattern {
  float shift;
  float shade;
};

// The point of a texture of width texels for a point of length 1 from the
// planet's center, inside the texture's border.
vec2 gasTexturePoint(vec3 point, float width) {
  float longitude = fract(atan(point.x, point.z) / (2.0 * gasPi));
  return vec2(
    (longitude * (width - 2.0) + 1.0) / width,
    asin(clamp(point.y, -1.0, 1.0)) / gasPi + 0.5
  );
}

GasPattern gasPatternAt(vec3 point) {
  vec4 texel =
    texture(uGasPattern, gasTexturePoint(point, uGasTextureWidths.x));
  return GasPattern(texel.r * 2.0 - 1.0, texel.g * 2.0 - 1.0);
}

// The gas's velocity at point. The fastest gas has a length of about 1.
vec3 gasVelocityAt(vec3 point) {
  vec4 texel =
    texture(uGasVelocity, gasTexturePoint(point, uGasTextureWidths.y));
  return texel.rgb * 2.0 - 1.0;
}

// The pattern of the flowing gas at normal, a point of length 1 from the
// planet's center.
//
// The gas flows for one cycle, and then starts again. There are two layers of
// it, half a cycle apart. Each one is invisible when it starts again.
GasPattern flowingGasPatternAt(Gas gas, vec3 normal) {
  float turn = gas.spin * 2.0 * gasPi;
  vec3 point = vec3(
    normal.x * cos(turn) - normal.z * sin(turn),
    normal.y,
    normal.x * sin(turn) + normal.z * cos(turn)
  );
  vec3 flowVector = gasVelocityAt(point) * gas.maxFlowLength;

  float phase1 = gas.flowPhase;
  float phase2 = fract(gas.flowPhase + 0.5);
  // Half a cycle back and half a cycle on, so that the gas moves less far from
  // its place in the texture.
  GasPattern pattern1 =
    gasPatternAt(normalize(point - flowVector * (phase1 - 0.5)));
  GasPattern pattern2 =
    gasPatternAt(normalize(point - flowVector * (phase2 - 0.5)));
  float share2 = abs(2.0 * phase1 - 1.0);
  return GasPattern(
    mix(pattern1.shift, pattern2.shift, share2),
    mix(pattern1.shade, pattern2.shade, share2)
  );
}
