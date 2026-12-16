// The sky as a panorama: a picture of all directions, in which the camera's
// turn left or right and its tilt up or down slide the picture. Include it
// after hole_pass.glsl.

// 1 if this layer shows the sky on the panorama, else 0.
uniform float uIsPanorama;
// Where the camera looks on the panorama, in logical pixels: minus its yaw
// and minus its pitch, each times uFocalLength.
uniform vec2 uPanoramaTurn;
// The cosine and sine of the camera's roll (Camera.roll).
uniform vec2 uPanoramaRoll;

// The direction that the panorama shows at pixel, in logical pixels from the
// top left. Without uIsPanorama, the ray through pixel.
vec3 skyBeforeHole(vec2 pixel) {
  if (uIsPanorama < 0.5) return rayThrough(pixel);
  vec2 offset = pixel - uTargetPixel;
  // As the camera would see it with no roll.
  vec2 level = vec2(
    offset.x * uPanoramaRoll.x + offset.y * uPanoramaRoll.y,
    offset.y * uPanoramaRoll.x - offset.x * uPanoramaRoll.y
  );
  vec2 angles = -(level + uPanoramaTurn) / uFocalLength;
  float yaw = angles.x;
  float pitch = clamp(angles.y, -0.5 * holePi, 0.5 * holePi);
  return vec3(cos(pitch) * sin(yaw), sin(pitch), cos(pitch) * cos(yaw));
}

// direction turned as the hole turns pass's ray. Unchanged if the hole does
// not bend the ray.
vec3 skyAfterHole(vec3 direction, HolePass pass) {
  if (!pass.isBent) return direction;
  float turn = pathValue(pass.share, turnRow) * turnLimit;
  // The ray turns from its direction away from across (directionAfter).
  vec3 axis = cross(pass.across, pass.direction);
  return direction * cos(turn) +
    cross(axis, direction) * sin(turn) +
    axis * (dot(axis, direction) * (1.0 - cos(turn)));
}
