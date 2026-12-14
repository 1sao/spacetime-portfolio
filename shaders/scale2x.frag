#version 460 core
#include <flutter/runtime_effect.glsl>

// Doubles the size of pixel art, and cuts the corners of its stairs (the Scale2x
// algorithm, also known as EPX): a new pixel takes the color of the two
// neighbors beside it if they are the same, and else the old pixel's color.
// Flat areas and checkerboards do not change.

uniform sampler2D uArt;
// In art pixels.
uniform vec2 uArtSize;

out vec4 fragColor;

vec3 artAt(vec2 pixel) {
  return texture(uArt, (pixel + 0.5) / uArtSize).rgb;
}

bool isSame(vec3 a, vec3 b) {
  return distance(a, b) < 0.02;
}

void main() {
  vec2 place = FlutterFragCoord().xy * 0.5;
  vec2 pixel = floor(place);
  vec2 side = sign(place - pixel - 0.5);
  vec3 beside = artAt(pixel + vec2(side.x, 0.0));
  vec3 above = artAt(pixel + vec2(0.0, side.y));
  vec3 oppositeBeside = artAt(pixel - vec2(side.x, 0.0));
  vec3 oppositeAbove = artAt(pixel - vec2(0.0, side.y));
  bool isCorner = isSame(beside, above) &&
    !isSame(beside, oppositeAbove) &&
    !isSame(above, oppositeBeside);
  fragColor = vec4(isCorner ? beside : artAt(pixel), 1.0);
}
