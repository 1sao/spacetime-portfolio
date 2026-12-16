import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bodies/gas_textures.dart';
import '../bodies/kepler_textures.dart';
import '../hole/hole_textures.dart';
import '../looks.dart';
import '../sky/sky_cache.dart';
import 'scene_detail.dart';
import 'shader_precompiler.dart';

final sceneTexturesProvider = FutureProvider<SceneTextures>((ref) async {
  final hole = ref.watch(looksProvider.select((looks) => looks.hole));
  final (gasProgram, keplerProgram, holeProgram, skyProgram) = await (
    FragmentProgram.fromAsset(gasTexturesAsset),
    FragmentProgram.fromAsset(keplerTexturesAsset),
    FragmentProgram.fromAsset(holeTexturesAsset),
    FragmentProgram.fromAsset(skyCacheAsset),
  ).wait;
  final sky = SkyCache(skyProgram);
  ref.onDispose(sky.dispose);
  sky.pixelSky.start();
  // A texture bakes when a shader first reads it, and the hole's layer reads
  // only the hole's textures. So the hole's step compiles the bakes it needs.
  await ref.read(shaderPrecompilerProvider).whenCompiled(SceneDetail.hole);
  // The provider can be gone by the time the programs have loaded.
  if (!ref.mounted) throw StateError('The scene was disposed while it loaded.');
  final textures = SceneTextures(
    gas: GasTextures.bake(gasProgram),
    kepler: KeplerTextures.bake(keplerProgram),
    hole: HoleTextures.bake(holeProgram, hole),
    sky: sky,
  );
  ref.onDispose(textures.dispose);
  return textures;
});

/// The textures that the scene's shaders read.
class SceneTextures {
  SceneTextures({
    required this.gas,
    required this.kepler,
    required this.hole,
    required this.sky,
  });

  final GasTextures gas;

  final KeplerTextures kepler;
  final HoleTextures hole;
  final SkyCache sky;

  /// Not of the sky.
  void dispose() {
    gas.dispose();
    kepler.dispose();
    hole.dispose();
  }
}
