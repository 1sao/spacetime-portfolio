// The sky's lattice: the directions that the sky image (cached_sky.glsl)
// has a pixel for. The sky depends on the direction only, so it turns with the
// camera and does not change when the camera moves.

// The number of lattice cells across each face of the cube around the
// camera (see latticePlace). hole_layer.dart sets it from the sky image.
uniform float uSkyCells;

// The cube around the camera: face 0 looks along +x, 1 along -x, 2 along
// +y, 3 along -y, 4 along +z and 5 along -z. normal is the direction the
// face looks along; across and along span the face.
void faceBasis(int face, out vec3 normal, out vec3 across, out vec3 along) {
  if (face == 0) {
    normal = vec3(1.0, 0.0, 0.0);
    across = vec3(0.0, 0.0, 1.0);
    along = vec3(0.0, 1.0, 0.0);
  } else if (face == 1) {
    normal = vec3(-1.0, 0.0, 0.0);
    across = vec3(0.0, 0.0, -1.0);
    along = vec3(0.0, 1.0, 0.0);
  } else if (face == 2) {
    normal = vec3(0.0, 1.0, 0.0);
    across = vec3(1.0, 0.0, 0.0);
    along = vec3(0.0, 0.0, 1.0);
  } else if (face == 3) {
    normal = vec3(0.0, -1.0, 0.0);
    across = vec3(1.0, 0.0, 0.0);
    along = vec3(0.0, 0.0, -1.0);
  } else if (face == 4) {
    normal = vec3(0.0, 0.0, 1.0);
    across = vec3(-1.0, 0.0, 0.0);
    along = vec3(0.0, 1.0, 0.0);
  } else {
    normal = vec3(0.0, 0.0, -1.0);
    across = vec3(1.0, 0.0, 0.0);
    along = vec3(0.0, 1.0, 0.0);
  }
}

// The lattice: a fixed set of directions that the sky image has a pixel for.
//
// The lattice divides each face of the cube around the camera into
// uSkyCells by uSkyCells cells. The cells are equal in angle, not in size
// on the face: a face spans pi/2 rad in each direction, and each cell
// pi / (2 uSkyCells) rad.

// The face that direction goes through, and where on that face, in cells
// from its corner: the middle of cell (i, j) is at (i + 0.5, j + 0.5).
vec2 latticePlace(vec3 direction, out int face) {
  // The face is the one on the axis along which direction goes furthest.
  vec3 size = abs(direction);
  face = size.x >= size.y && size.x >= size.z ? (direction.x > 0.0 ? 0 : 1)
    : size.y >= size.z ? (direction.y > 0.0 ? 2 : 3)
    : (direction.z > 0.0 ? 4 : 5);
  vec3 normal;
  vec3 across;
  vec3 along;
  faceBasis(face, normal, across, along);
  // The direction's two angles from the face's middle, each from -pi/4 to
  // pi/4.
  vec2 angles = atan(
    vec2(dot(direction, across), dot(direction, along)) /
      dot(direction, normal)
  );
  return angles / (1.5707963 / uSkyCells) + 0.5 * uSkyCells;
}
