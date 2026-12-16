import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers.dart';
import '../../../space/system/body_look.dart';
import '../../pixel_art/plain_shapes.dart';
import '../loading/scene_detail.dart';
import '../loading/scene_textures.dart';
import '../looks.dart';
import 'body_layer.dart';

final bodyLayersFactoryProvider = FutureProvider.autoDispose
    .family<List<BodyLayer> Function(), SceneDetail>((ref, detail) async {
      if (detail == SceneDetail.hole) return () => const <BodyLayer>[];
      final looks = ref.watch(looksProvider);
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
          RingedLook() => (ringedProgram, textures.largeGas),
          FlatLook() => (flatProgram!, null),
        };
        return BodyLayer(
          program,
          look,
          drawnLook: look.plain,
          holeLook: looks.hole,
          lighting: looks.lighting.plain,
          planetTextures: planetTextures,
          holeTextures: textures.hole,
          drawnShading: .plain,
          drawnDisk: .plain,
        );
      }

      return () => [for (final body in bodies) layerOf(body.look)];
    });
