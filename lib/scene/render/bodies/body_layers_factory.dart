import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers.dart';
import '../../../space/system/body_look.dart';
import '../loading/scene_detail.dart';
import '../loading/scene_textures.dart';
import '../looks.dart';
import 'body_layer.dart';

final bodyLayersFactoryProvider = FutureProvider.autoDispose
    .family<List<BodyLayer> Function(), SceneDetail>((ref, detail) async {
      if (detail == SceneDetail.hole) return () => const <BodyLayer>[];
      final looks = ref.watch(looksProvider);
      // Watch only the looks. Without this, the scene goes blank for a moment
      // each time a camera slider moves.
      ref.watch(
        bodiesBySectionProvider.select(
          (bodies) => Object.hashAll(bodies.values.map((body) => body.look)),
        ),
      );
      final bodies = ref.read(bodiesBySectionProvider).values;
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
          RingedLook(:final turbulence) => (
            ringedProgram,
            textures.gas.of(turbulence.flow),
          ),
          FlatLook() => (flatProgram!, null),
        };
        return BodyLayer(
          program,
          look,
          holeLook: looks.hole,
          lighting: looks.lighting,
          planetTextures: planetTextures,
          holeTextures: textures.hole,
          artTable: textures.art.ofBody(look),
        );
      }

      return () => [for (final body in bodies) layerOf(body.look)];
    });
