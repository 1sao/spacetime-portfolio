// The sky image: the nebula, on the faces of the cube around the camera in
// two rows of three. Needs cube_face.glsl.

// The image's cells across a face. Each cell is one pixel and spans an equal
// angle.
uniform float uSkyCells;
// Each pixel holds sqrt(light / 2), which keeps more of the dim light in 8
// bits.
uniform sampler2D uSkyImage;

// The sky in direction, blended between the four nearest cells by the
// texture's own filtering.
vec3 skyImageAt(vec3 direction) {
  CubeFace face = cubeFaceFacing(direction);
  float cellsPerAngle = uSkyCells / quarterTurn;
  // Keep the read half a cell inside the face. Without this, it blends in
  // the next face in the image, which is not the next face on the sky.
  vec2 placeOnFace = clamp(
    anglesOf(face, direction) * cellsPerAngle + 0.5 * uSkyCells,
    0.5,
    uSkyCells - 0.5
  );
  vec2 faceCorner =
    vec2(mod(face.index, 3.0), floor(face.index / 3.0)) * uSkyCells;
  vec3 stored = texture(
    uSkyImage,
    (faceCorner + placeOnFace) / (uSkyCells * vec2(3.0, 2.0))
  ).rgb;
  return stored * stored * 2.0;
}
