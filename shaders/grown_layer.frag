#version 460 core

// Grows a layer from art pixels to the screen, at any place between device
// pixels. A device pixel where two art pixels meet mixes their colors, and
// all others show the color of one art pixel.

#include <flutter/runtime_effect.glsl>

// Where the layer's image starts, and its size, in art pixels.
uniform vec2 uImageOrigin;
uniform vec2 uImageSize;
uniform float uDevicePixelsPerArtPixel;
uniform sampler2D uImage; // one texel for each art pixel

out vec4 fragColor;

void main() {
  vec2 artPixel = FlutterFragCoord().xy;
  vec2 nearestEdge = floor(artPixel + 0.5);
  vec2 devicePixelsFromEdge =
      (artPixel - nearestEdge) * uDevicePixelsPerArtPixel;
  // Within half a device pixel of an edge, read between the centers of its two
  // texels, so that the linear sampler blends them. Elsewhere, read the center
  // of a texel, which gives its own color.
  vec2 texel = nearestEdge + clamp(devicePixelsFromEdge, -0.5, 0.5);
  fragColor = texture(uImage, (texel - uImageOrigin) / uImageSize);
}
