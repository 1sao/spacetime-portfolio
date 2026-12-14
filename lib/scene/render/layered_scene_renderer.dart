import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../space/frame_snapshot.dart';
import '../pixel_art/pixel_grid.dart';
import '../pixel_art/plain_shapes.dart';
import 'bodies/body_layer.dart';
import 'bodies/body_layers_factory.dart';
import 'crossfade_scene_renderer.dart';
import 'hole/hole_layer.dart';
import 'loading/scene_detail.dart';
import 'loading/scene_textures.dart';
import 'looks.dart';
import 'scene_renderer.dart';
import 'scene_resolution.dart';

final layeredSceneRendererProvider = FutureProvider.autoDispose
    .family<SceneRenderer, SceneDetail>(
      (ref, detail) async {
        final siteLook = ref.watch(looksProvider.select((looks) => looks.hole));
        final look = ref.watch(hasPlainShapesProvider)
            ? siteLook.plain
            : siteLook;
        final (program, textures, createBodyLayers) = await (
          FragmentProgram.fromAsset(holeLayerAsset),
          ref.watch(sceneTexturesProvider.future),
          ref.watch(bodyLayersFactoryProvider(detail).future),
        ).wait;
        if (!ref.mounted) {
          throw StateError('The scene was disposed while it loaded.');
        }
        LayeredSceneRenderer makeRenderer() {
          final holeLayer = HoleLayer(program, look, textures: textures);
          final bodyLayers = createBodyLayers();
          ref.onDispose(() {
            holeLayer.dispose();
            for (final layer in bodyLayers) {
              layer.dispose();
            }
          });
          return LayeredSceneRenderer(holeLayer, bodyLayers);
        }

        // Each frame of a crossfade needs its own shaders: Skwasm changes the
        // uniforms of a shader that has already drawn.
        return CrossfadeSceneRenderer(
          current: makeRenderer(),
          outgoing: makeRenderer(),
        );
      },
      // A shader that fails to load fails again, and a retry delays the scene.
      retry: (_, _) => null,
    );

/// Draws the hole and the sky, then each body over them, the farthest first.
/// Each layer has its own shader.
class LayeredSceneRenderer implements SceneRenderer {
  /// [_bodyLayers] has a layer for each of [FrameSnapshot.bodies], or is empty
  /// if the bodies are not drawn.
  LayeredSceneRenderer(this._holeLayer, this._bodyLayers);

  final HoleLayer _holeLayer;
  final List<BodyLayer> _bodyLayers;

  @override
  void paint(
    Canvas canvas,
    FrameSnapshot frame,
    SceneResolution resolution, {
    required List<Rect> parts,
  }) {
    final FrameSnapshot(:bodies, :camera) = frame;
    _holeLayer
      ..set(frame, resolution)
      ..paintBehind(canvas, frame, resolution);
    resolution.drawLayer(
      canvas,
      frame,
      Vector3.zero(),
      parts,
      _holeLayer.fragmentShader,
    );
    if (_bodyLayers.isEmpty) return;

    assert(
      bodies.length == _bodyLayers.length,
      'There are ${bodies.length} bodies and ${_bodyLayers.length} layers.',
    );

    double squaredDistanceTo(int index) =>
        bodies[index].sphere.center.distanceToSquared(camera.position);

    final farthestFirst = List.generate(bodies.length, (index) => index)
      ..sort((a, b) => squaredDistanceTo(b).compareTo(squaredDistanceTo(a)));
    for (final index in farthestFirst) {
      final layer = _bodyLayers[index];
      final pose = bodies[index];
      final bodyParts = [
        for (final box in layer.boxesOf(pose, frame, resolution))
          for (final part in parts)
            if (part.overlaps(box)) part.intersect(box),
      ];
      if (bodyParts.isEmpty) continue;
      layer.set(pose, frame, resolution);
      resolution.drawLayer(
        canvas,
        frame,
        pose.sphere.center,
        bodyParts,
        layer.fragmentShader,
      );
    }
  }
}
