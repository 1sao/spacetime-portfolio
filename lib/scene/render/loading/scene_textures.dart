import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../pixel_art/body_ramps.dart';
import '../../pixel_art/hole_layer_ramps.dart';
import '../../pixel_art/pixel_art_table.dart';
import '../../pixel_art/sky/sky_look.dart';
import '../../pixel_art/sky/sky_textures.dart';
import '../bodies/gas_textures.dart';
import '../bodies/kepler_textures.dart';
import '../hole/hole_textures.dart';
import '../looks.dart';
import 'scene_detail.dart';
import 'shader_precompiler.dart';

final sceneTexturesProvider = FutureProvider<SceneTextures>((ref) async {
  final hole = ref.watch(looksProvider.select((looks) => looks.hole));
  final (gasProgram, keplerProgram, holeProgram, skyProgram) = await (
    FragmentProgram.fromAsset(gasTexturesAsset),
    FragmentProgram.fromAsset(keplerTexturesAsset),
    FragmentProgram.fromAsset(holeTexturesAsset),
    FragmentProgram.fromAsset(skyTexturesAsset),
  ).wait;
  // TODO: Look into baking the art tables into assets at build time. They
  //  block the main thread at load, longer on phones, and their ramps never
  //  change at run time.

  // Compute the art colors before the wait for the hole's step, so that the
  // CPU works while the step compiles in the background.
  final art = await PixelArtTables.compute(
    holeLayer: holeLayerRamps,
    bodies: bodyRamps,
  );
  final stopOwningArt = ref.ownOrStop(art.dispose);
  // A texture bakes when a shader first reads it, and the hole's step draws
  // only the hole and the sky, which read only their own textures. So the
  // hole's step compiles the bakes it needs.
  await ref.read(shaderPrecompilerProvider).whenCompiled(SceneDetail.hole);
  if (!ref.mounted) throw _disposedError();
  final textures = SceneTextures(
    gas: GasTextures.bake(gasProgram),
    kepler: KeplerTextures.bake(keplerProgram),
    hole: HoleTextures.bake(holeProgram, hole),
    sky: SkyTextures.bake(skyProgram, seed: nebulaSeed, ramps: skyRamps),
    art: art,
  );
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
  final SkyTextures sky;
  final PixelArtTables art;

  void dispose() {
    gas.dispose();
    kepler.dispose();
    hole.dispose();
    sky.dispose();
    art.dispose();
  }
}
