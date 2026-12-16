import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers.dart';
import '../../../space/system/body_look.dart';
import '../../pixel_art/drawn_disk.dart';
import '../../pixel_art/plain_shapes.dart';
import '../loading/scene_detail.dart';
import '../loading/scene_textures.dart';
import '../looks.dart';
import 'body_layer.dart';

final bodyLayersFactoryProvider = FutureProvider.autoDispose
    .family<List<BodyLayer> Function(), SceneDetail>((ref, detail) async {
      if (detail == SceneDetail.hole) return () => const <BodyLayer>[];
      final looks = ref.watch(looksProvider);
      final hasPlainShapes = ref.watch(hasPlainShapesProvider);
      final drawnDisk = hasPlainShapes
          ? ref.watch(diskTuningProvider.select((tuning) => tuning.disk))
          : DrawnDisk.none;
      final bodies = ref.watch(bodiesBySectionProvider).values;
      final hasFlatLook = bodies.any((body) => body.look is FlatLook);
      final (keplerProgram, ringedProgram, flatProgram, textures) = await (
        FragmentProgram.fromAsset(keplerLayerAsset),
        FragmentProgram.fromAsset(ringedLayerAsset),
        // Only the tests draw a FlatLook, so the site never loads its shader.
        hasFlatLook
            ? FragmentProgram.fromAsset(flatLayerAsset)
            : Future<FragmentProgram?>.value(),
        ref.watch(sceneTexturesProvider.future),
      ).wait;
      BodyLayer layerOf(BodyLook look) {
        final (program, planetTextures) = switch (look) {
          KeplerLook() => (keplerProgram, textures.kepler),
          RingedLook() => (
            ringedProgram,
            hasPlainShapes ? textures.largeGas : textures.gas,
          ),
          FlatLook() => (flatProgram!, null),
        };
        return BodyLayer(
          program,
          look,
          drawnLook: hasPlainShapes ? look.plain : look,
          holeLook: looks.hole,
          lighting: hasPlainShapes ? looks.lighting.plain : looks.lighting,
          planetTextures: planetTextures,
          holeTextures: textures.hole,
          drawnShading: hasPlainShapes ? .plain : .none,
          drawnDisk: drawnDisk,
        );
      }

      return () => [for (final body in bodies) layerOf(body.look)];
    });
