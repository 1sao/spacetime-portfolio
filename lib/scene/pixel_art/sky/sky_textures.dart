import 'dart:ui';

import '../../render/shader/baked_image.dart';
import '../../render/shader/checked_uniforms.dart';
import '../ramp.dart';
import 'sky_look.dart';

const skyTexturesAsset = 'shaders/sky_textures.frag';

/// The nebula, baked once at load by `shaders/sky_textures.frag`, and the
/// colors that the sky's layer gives it. [cells] is the number of pixels
/// across one face of the cube around the camera.
class SkyTextures {
  const SkyTextures(
    this.image, {
    required this.seed,
    required this.cells,
    required this.ramps,
  });

  /// Bakes the clouds' density and warmth with [program],
  /// `shaders/sky_textures.frag`, with [ramps]' colors. Each [seed] gives
  /// other clouds.
  factory SkyTextures.bake(
    FragmentProgram program, {
    required int seed,
    required SkyRamps ramps,
  }) {
    assert(
      ramps.cold.artColors.length == skyToneCount &&
          ramps.warm.artColors.length == skyToneCount,
      'Each sky ramp needs one art color for each of the shader\'s tones.',
    );
    final shader = program.fragmentShader();
    shader.getSingleUniformFloat('uSkyCells').set(_cellsAcrossFace.toDouble());
    shader.getSingleUniformFloat('uSeed').set(seed.toDouble());
    final image = shader.bakeAndDispose(
      3 * _cellsAcrossFace,
      2 * _cellsAcrossFace,
    );
    return SkyTextures(
      image,
      seed: seed,
      cells: _cellsAcrossFace,
      ramps: _rampsImage([ramps.cold, ramps.warm]),
    );
  }

  /// The image's cells across a face. A cell spans a little less than an art
  /// pixel in the middle of the screen, so the clouds keep their detail.
  static const _cellsAcrossFace = 384;

  /// The density and the warmth in each direction, as
  /// `shaders/include/sky/sky_image.glsl` reads them.
  final Image image;

  /// The seed that the nebula was baked with. The sky's layer places its
  /// stars with it too, so that each seed gives a whole sky of its own.
  final int seed;
  final int cells;

  /// The nebula's art colors: a row for each ramp, cold and then warm, with a
  /// pixel for each tone.
  final Image ramps;

  void dispose() {
    image.dispose();
    ramps.dispose();
  }

  /// An image with a row of pixels for each of [ramps], one for each of its
  /// art colors.
  static Image _rampsImage(List<Ramp> ramps) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..blendMode = .src;
    for (final (y, ramp) in ramps.indexed) {
      for (final (x, color) in ramp.artColors.indexed) {
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
          paint..color = color,
        );
      }
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(skyToneCount, ramps.length);
    picture.dispose();
    return image;
  }
}
