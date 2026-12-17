// The sky as a panorama: a picture of all directions, in which the camera's
// turn left or right and its tilt up or down slide the picture. Include it
// after hole_pass.glsl.

// Where the camera looks on the panorama, in logical pixels: minus its yaw
// and minus its pitch, each times uFocalLength.
uniform vec2 uPanoramaTurn;
// The cosine and sine of the camera's roll (Camera.roll).
uniform vec2 uPanoramaRoll;

// The direction that the panorama shows at pixel, in logical pixels from the
// top left.
vec3 skyBeforeHole(vec2 pixel) {
  vec2 offset = pixel - uTargetPixel;
  // As the camera would see it with no roll.
  vec2 level = vec2(
    offset.x * uPanoramaRoll.x + offset.y * uPanoramaRoll.y,
    offset.y * uPanoramaRoll.x - offset.x * uPanoramaRoll.y
  );
  vec2 angles = -(level + uPanoramaTurn) / uFocalLength;
  float yaw = angles.x;
  float pitch = angles.y;
  // Past a pole, continue over it, to the sky behind it, upside down. Without
  // this, each row past the pole shows one direction.
  if (abs(pitch) > 0.5 * holePi) {
    pitch = sign(pitch) * holePi - pitch;
    yaw += holePi;
  }
  return vec3(cos(pitch) * sin(yaw), sin(pitch), cos(pitch) * cos(yaw));
}

// The yaw and the pitch of direction on the panorama, in rad. Past a pole,
// the panorama shows direction at other angles.
vec2 panoramaAnglesOf(vec3 direction) {
  return vec2(
    atan(direction.x, direction.z),
    asin(clamp(direction.y, -1.0, 1.0))
  );
}

// The offset on the screen, in logical pixels, of level: an offset on the
// panorama with no roll.
vec2 screenOffsetOf(vec2 level) {
  return vec2(
    level.x * uPanoramaRoll.x - level.y * uPanoramaRoll.y,
    level.x * uPanoramaRoll.y + level.y * uPanoramaRoll.x
  );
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
