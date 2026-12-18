import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../pixel_art/body_ramps.dart';
import '../../pixel_art/hole_layer_ramps.dart';
import '../../pixel_art/pixel_art_table.dart';
import '../../pixel_art/ramp.dart';
import '../../pixel_art/sky/nebula.dart';
import '../../pixel_art/sky/sky_image.dart';
import '../bodies/gas_textures.dart';
import '../bodies/kepler_textures.dart';
import '../hole/hole_textures.dart';
import '../looks.dart';
import 'scene_detail.dart';
import 'shader_precompiler.dart';

final sceneTexturesProvider = FutureProvider<SceneTextures>((ref) async {
  final hole = ref.watch(looksProvider.select((looks) => looks.hole));
  final (gasProgram, keplerProgram, holeProgram) = await (
    FragmentProgram.fromAsset(gasTexturesAsset),
    FragmentProgram.fromAsset(keplerTexturesAsset),
    FragmentProgram.fromAsset(holeTexturesAsset),
  ).wait;
  // TODO: Look into baking the nebula and the art tables into assets at build
  //  time. They block the main thread for about 0.4 s at load, longer on
  //  phones, and their seeds and ramps never change at run time.

  // Compute the sky and the art colors before the wait for the hole's step,
  // so that the CPU works while the step compiles in the background.
  // Take the art tables' contrast and saturation out of the sky's colors, so
  // that each sky color maps back to its own art color.
  final sky = await Nebula.compute().toImage(
    ramps: skyRamps,
    lightToStore: (color) => color.withoutPixelArtContrastAndSaturation,
  );
  final stopOwningSky = ref.ownOrStop(sky.dispose);
  final art = await PixelArtTables.compute(
    holeLayer: holeLayerRamps,
    bodies: bodyRamps,
  );
  final stopOwningArt = ref.ownOrStop(art.dispose);
  // A texture bakes when a shader first reads it, and the hole's layer reads
  // only the hole's textures. So the hole's step compiles the bakes it needs.
  await ref.read(shaderPrecompilerProvider).whenCompiled(SceneDetail.hole);
  if (!ref.mounted) throw _disposedError();
  final textures = SceneTextures(
    gas: GasTextures.bake(gasProgram),
    kepler: KeplerTextures.bake(keplerProgram),
    hole: HoleTextures.bake(holeProgram, hole),
    sky: sky,
    art: art,
  );
  stopOwningSky();
  stopOwningArt();
  ref.onDispose(textures.dispose);
  return textures;
});

// A new error each time, so that each carries the stack trace of its throw.
StateError _disposedError() =>
    StateError('The scene was disposed while it loaded.');

extension on Ref {
  /// Calls [dispose] when the provider is disposed. If it already is, calls
  /// [dispose] now and throws, so that the load stops and nothing leaks.
  /// Returns what stops the call, for when another owner takes over.
  void Function() ownOrStop(void Function() dispose) {
    if (!mounted) {
      dispose();
      throw _disposedError();
    }
    return onDispose(dispose);
  }
}

/// The images that the scene's shaders read.
class SceneTextures {
  SceneTextures({
    required this.gas,
    required this.kepler,
    required this.hole,
    required this.sky,
    required this.art,
  });

  final GasTextures gas;
  final KeplerTextures kepler;
  final HoleTextures hole;
  final SkyImage sky;
  final PixelArtTables art;

  void dispose() {
    gas.dispose();
    kepler.dispose();
    hole.dispose();
    sky.dispose();
    art.dispose();
  }
}
