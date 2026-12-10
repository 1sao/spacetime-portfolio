import 'dart:ui';

/// The textures that one of the planet shaders in `shaders/include/` reads.
abstract interface class PlanetTextures {
  /// In the order in which the shader's file declares their samplers.
  List<Image> get images;

  /// Sets the shader's uniforms for the sizes of [images].
  void setSizes(FragmentShader shader);
}
