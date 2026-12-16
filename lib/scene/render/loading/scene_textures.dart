import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../pixel_art/nebula.dart';
import '../../pixel_art/pixel_art.dart';
import '../../pixel_art/pixel_art_table.dart';
import '../../pixel_art/ramps.dart';
import '../bodies/gas_textures.dart';
import '../bodies/kepler_textures.dart';
import '../hole/hole_textures.dart';
import '../looks.dart';
import '../sky/sky_image.dart';
import 'scene_detail.dart';
import 'shader_precompiler.dart';

final sceneTexturesProvider = FutureProvider<SceneTextures>((ref) async {
  final hole = ref.watch(looksProvider.select((looks) => looks.hole));
  final (gasProgram, keplerProgram, holeProgram) = await (
    FragmentProgram.fromAsset(gasTexturesAsset),
    FragmentProgram.fromAsset(keplerTexturesAsset),
    FragmentProgram.fromAsset(holeTexturesAsset),
  ).wait;
  // Compute the sky and the art colors before the wait for the hole's step:
  // they take the CPU, and the step compiles on its own.
  final sky = await Nebula.compute().toImage(
    ramps: nebulaRamps,
    change: ArtGrading.undo,
  );
  ref.own(sky.dispose);
  final art = await PixelArtTables.compute();
  ref.own(art.dispose);
  // A texture bakes when a shader first reads it, and the hole's layer reads
  // only the hole's textures. So the hole's step compiles the bakes it needs.
  await ref.read(shaderPrecompilerProvider).whenCompiled(SceneDetail.hole);
  if (!ref.mounted) throw _disposedError;
  final textures = SceneTextures(
    gas: GasTextures.bake(gasProgram),
    kepler: KeplerTextures.bake(keplerProgram),
    hole: HoleTextures.bake(holeProgram, hole),
    sky: sky,
    art: art,
  );
  ref.onDispose(textures.dispose);
  return textures;
});

final _disposedError = StateError('The scene was disposed while it loaded.');

extension on Ref {
  /// Calls [dispose] when the provider is disposed, or at once if it already
  /// is. Without this, an image made after the provider is gone would leak.
  void own(void Function() dispose) {
    if (!mounted) {
      dispose();
      throw _disposedError;
    }
    onDispose(dispose);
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

  /// Disposes all but [sky] and [art], which the provider disposes, because
  /// they are ready before the other textures bake.
  void dispose() {
    gas.dispose();
    kepler.dispose();
    hole.dispose();
  }
}
