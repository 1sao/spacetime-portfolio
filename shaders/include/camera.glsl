// The camera.

// For a soft scene, which is drawn smaller and scaled up (SceneSoftness in
// lib/space/scene_softness.dart): its size as a fraction of the window's, and
// the border around it, in its own pixels. The border is out of the window.
uniform float uScale;
uniform float uBorder;

// Where the camera's target lands, in logical pixels from the top left.
uniform vec2 uTargetPixel;
// Drawn pixels for each logical pixel: device pixels, or fewer for a soft
// scene.
uniform float uPixelRatio;
// How far the camera zooms in, in logical pixels (Camera.focalLength): a
// point s units to the side for each unit ahead lands uFocalLength * s pixels
// from uTargetPixel.
uniform float uFocalLength;
// The camera's position.
uniform vec3 uCamera;
// The camera's directions, each of length 1: where it looks, its right and
// its up.
uniform vec3 uForward;
uniform vec3 uRight;
uniform vec3 uUp;

// The pixel of the screen, in logical pixels, that is drawn at fragCoord.
vec2 pixelAt(vec2 fragCoord) {
  return (fragCoord - uBorder) / uScale;
}

// The direction of the ray from the camera through pixel, of length 1.
vec3 rayThrough(vec2 pixel) {
  // The slope of the ray through this pixel (see uFocalLength).
  vec2 slope = (pixel - uTargetPixel) / uFocalLength;
  // Pixel y counts down, so the direction subtracts uUp.
  return normalize(uForward + slope.x * uRight - slope.y * uUp);
}
