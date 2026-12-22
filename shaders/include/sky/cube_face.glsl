// A face of the cube around the camera, on which the sky is stored.
//
// A place on a face is given by two angles from the face's middle, across
// and along it, each from -pi/4 to pi/4. Equal angles, not equal steps on the
// face, so that a cell near a corner covers about as much sky as one in the
// middle.

const float quarterTurn = 1.5707963;

struct CubeFace {
  // 0 to 5: right, left, up, down, front, back.
  float index;
  // The direction to the face's middle, and its two axes.
  vec3 normal;
  vec3 across;
  vec3 along;
};

// The face with index: 0 to 5 for right, left, up, down, front, back.
CubeFace cubeFaceAt(float index) {
  if (index < 0.5) {
    return CubeFace(0.0, vec3(1, 0, 0), vec3(0, 0, 1), vec3(0, 1, 0));
  }
  if (index < 1.5) {
    return CubeFace(1.0, vec3(-1, 0, 0), vec3(0, 0, -1), vec3(0, 1, 0));
  }
  if (index < 2.5) {
    return CubeFace(2.0, vec3(0, 1, 0), vec3(1, 0, 0), vec3(0, 0, 1));
  }
  if (index < 3.5) {
    return CubeFace(3.0, vec3(0, -1, 0), vec3(1, 0, 0), vec3(0, 0, -1));
  }
  if (index < 4.5) {
    return CubeFace(4.0, vec3(0, 0, 1), vec3(-1, 0, 0), vec3(0, 1, 0));
  }
  return CubeFace(5.0, vec3(0, 0, -1), vec3(1, 0, 0), vec3(0, 1, 0));
}

// The face that direction goes through: the one on the axis along which it
// goes farthest.
CubeFace cubeFaceFacing(vec3 direction) {
  vec3 size = abs(direction);
  if (size.x >= size.y && size.x >= size.z) {
    return cubeFaceAt(direction.x > 0.0 ? 0.0 : 1.0);
  }
  if (size.y >= size.z) return cubeFaceAt(direction.y > 0.0 ? 2.0 : 3.0);
  return cubeFaceAt(direction.z > 0.0 ? 4.0 : 5.0);
}

// The angles of direction from the face's middle, across and along it.
vec2 anglesOf(CubeFace face, vec3 direction) {
  return atan(
    vec2(dot(direction, face.across), dot(direction, face.along)) /
      dot(direction, face.normal)
  );
}

// The direction at angles from the face's middle, of length 1.
vec3 directionAt(CubeFace face, vec2 angles) {
  vec2 slope = tan(angles);
  return normalize(face.normal + slope.x * face.across + slope.y * face.along);
}
