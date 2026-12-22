// The sky as a panorama: a picture of all directions, in which the camera's
// turn left or right and its tilt up or down slide the picture. Include it
// after hole_pass.glsl.

// Where the camera looks on the panorama, in logical pixels: minus its yaw
// and minus its pitch, each times uFocalLength.
uniform vec2 uPanoramaTurn;
// The cosine and sine of the camera's roll (Camera.roll).
uniform vec2 uPanoramaRoll;

// offset, on the screen, as it would be if the camera had no roll.
vec2 withoutRoll(vec2 offset) {
  return vec2(
    offset.x * uPanoramaRoll.x + offset.y * uPanoramaRoll.y,
    offset.y * uPanoramaRoll.x - offset.x * uPanoramaRoll.y
  );
}

// The opposite of withoutRoll.
vec2 withRoll(vec2 offset) {
  return vec2(
    offset.x * uPanoramaRoll.x - offset.y * uPanoramaRoll.y,
    offset.x * uPanoramaRoll.y + offset.y * uPanoramaRoll.x
  );
}

// The direction that the panorama shows at pixel, in logical pixels from the
// top left.
vec3 panoramaDirectionAt(vec2 pixel) {
  vec2 angles =
    -(withoutRoll(pixel - uTargetPixel) + uPanoramaTurn) / uFocalLength;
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

// vector turned by angle around axis, which has a length of 1.
vec3 rotatedAround(vec3 axis, vec3 vector, float angle) {
  return vector * cos(angle) +
    cross(axis, vector) * sin(angle) +
    axis * (dot(axis, vector) * (1.0 - cos(angle)));
}

// direction turned as the hole turns pass's ray. Unchanged if the hole does
// not bend the ray.
vec3 bentByHole(vec3 direction, HolePass pass) {
  if (!pass.isBent) return direction;
  // Around this axis, the ray turns toward the hole, as in directionAfter.
  vec3 axis = cross(pass.across, pass.direction);
  return rotatedAround(axis, direction, turnOf(pass));
}
