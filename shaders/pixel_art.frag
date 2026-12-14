#version 460 core
#include <flutter/runtime_effect.glsl>

// Turns the scene, drawn small (PixelArtRenderer), into pixel art. One logical
// pixel of its canvas is one art pixel.

uniform sampler2D uScene;
// The size of uScene, in its own pixels.
uniform vec2 uSceneSize;
// The pixels of uScene across one art pixel: more than 1 for a supersampled
// scene. Its linear filter averages 2.
uniform float uSamples;
// The art pixels around the screen, on each side, that the sharpening reads.
uniform float uBorder;

uniform float uSharpness;

#include "include/pixel_art.glsl"

out vec4 fragColor;

vec3 sceneAt(vec2 artPixel) {
  vec2 texel = (artPixel + uBorder + 0.5) * uSamples;
  return texture(uScene, texel / uSceneSize).rgb;
}

void main() {
  vec2 artPixel = floor(FlutterFragCoord().xy);
  vec3 color = sceneAt(artPixel);

  vec3 around = 0.25 * (
    sceneAt(artPixel + vec2(1.0, 0.0)) + sceneAt(artPixel - vec2(1.0, 0.0)) +
    sceneAt(artPixel + vec2(0.0, 1.0)) + sceneAt(artPixel - vec2(0.0, 1.0))
  );
  color = clamp(color + uSharpness * (color - around), 0.0, 1.0);

  fragColor = vec4(pixelArtColor(color, artPixel), 1.0);
}
