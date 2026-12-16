import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../pixel_art/drawn_disk.dart';
import '../../pixel_art/pixel_sky.dart';
import '../../pixel_art/plain_shapes.dart';
import '../bodies/gas_textures.dart';
import '../bodies/kepler_textures.dart';
import '../hole/hole_textures.dart';
import '../looks.dart';
import '../sky/sky_cache.dart';
import 'scene_detail.dart';
import 'shader_precompiler.dart';

final sceneTexturesProvider = FutureProvider<SceneTextures>((ref) async {
  final hole = ref.watch(looksProvider.select((looks) => looks.hole));
  final hasPlainShapes = ref.watch(hasPlainShapesProvider);
  final (patternTexels, patternCells) = ref.watch(
    diskTuningProvider.select(
      (tuning) => (tuning.patternTexels, tuning.patternCells),
    ),
  );
  final (gasProgram, keplerProgram, holeProgram, skyProgram) = await (
    FragmentProgram.fromAsset(gasTexturesAsset),
    FragmentProgram.fromAsset(keplerTexturesAsset),
    FragmentProgram.fromAsset(holeTexturesAsset),
    FragmentProgram.fromAsset(skyCacheAsset),
  ).wait;
  final sky = SkyCache(skyProgram);
  ref.onDispose(sky.dispose);
  if (ref.read(hasDrawnSkyProvider)) sky.pixelSky.start();
  // A texture bakes when a shader first reads it, and the hole's layer reads
  // only the hole's textures. So the hole's step compiles the bakes it needs.
  await ref.read(shaderPrecompilerProvider).whenCompiled(SceneDetail.hole);
  // The provider can be gone by the time the programs have loaded.
  if (!ref.mounted) throw StateError('The scene was disposed while it loaded.');
  final textures = SceneTextures(
    gas: GasTextures.bake(gasProgram, isPlain: hasPlainShapes),
    bakeLargeGas: () =>
        GasTextures.bake(gasProgram, isPlain: true, shapeSize: 2),
    kepler: KeplerTextures.bake(keplerProgram, isPlain: hasPlainShapes),
    hole: HoleTextures.bake(
      holeProgram,
      hole,
      plainTexels: hasPlainShapes ? patternTexels : null,
      patternCells: hasPlainShapes ? patternCells : 10,
    ),
    sky: sky,
  );
  ref.onDispose(textures.dispose);
  return textures;
});

/// The textures that the scene's shaders read.
class SceneTextures {
  SceneTextures({
    required this.gas,
    required this._bakeLargeGas,
    required this.kepler,
    required this.hole,
    required this.sky,
  });

  final GasTextures gas;

  final GasTextures Function() _bakeLargeGas;
  GasTextures? _largeGas;

  /// With shapes twice as large, for the plain shapes of pixel art. Baked at
  /// the first use, because few scenes need it.
  GasTextures get largeGas => _largeGas ??= _bakeLargeGas();

  final KeplerTextures kepler;
  final HoleTextures hole;
  final SkyCache sky;

  /// Not of the sky.
  void dispose() {
    gas.dispose();
    _largeGas?.dispose();
    kepler.dispose();
    hole.dispose();
  }
}
