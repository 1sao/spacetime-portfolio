import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../space/frame_snapshot.dart';
import '../pixel_art/art_pixel_grid.dart';
import '../pixel_art/layer_grower.dart';
import '../pixel_art/sky/sky_layer.dart';
import 'bodies/body_layer.dart';
import 'bodies/body_layers_factory.dart';
import 'crossfade_scene_renderer.dart';
import 'hole/hole_layer.dart';
import 'loading/scene_detail.dart';
import 'loading/scene_textures.dart';
import 'looks.dart';
import 'scene_renderer.dart';

final layeredSceneRendererProvider = FutureProvider.autoDispose
    .family<SceneRenderer, SceneDetail>(
      (ref, detail) async {
        final look = ref.watch(looksProvider.select((looks) => looks.hole));
        final (
          program,
          skyLayerProgram,
          grower,
          textures,
          createBodyLayers,
        ) = await (
          FragmentProgram.fromAsset(holeLayerAsset),
          FragmentProgram.fromAsset(skyLayerAsset),
          ref.watch(layerGrowerProvider.future),
          ref.watch(sceneTexturesProvider.future),
          ref.watch(bodyLayersFactoryProvider(detail).future),
        ).wait;
        if (!ref.mounted) {
          throw StateError('The scene was disposed while it loaded.');
        }
        LayeredSceneRenderer makeRenderer() {
          final holeLayer = HoleLayer(
            program,
            look,
            skyLayerProgram: skyLayerProgram,
            textures: textures,
            grower: grower,
          );
          final bodyLayers = createBodyLayers();
          ref.onDispose(() {
            holeLayer.dispose();
            for (final layer in bodyLayers) {
              layer.dispose();
            }
          });
          return LayeredSceneRenderer(holeLayer, bodyLayers, grower);
        }

        // Each frame of a crossfade needs its own shaders: Skwasm changes the
        // uniforms of a shader that has already drawn.
        return CrossfadeSceneRenderer(
          current: makeRenderer(),
          outgoing: makeRenderer(),
          crossfade: textures.art.crossfade,
        );
      },
      // A shader that fails to load fails again, and a retry delays the scene.
      retry: (_, _) => null,
    );

/// Draws the sky, then the hole, then each body over them, the farthest
/// first. Each layer has its own shader.
class LayeredSceneRenderer implements SceneRenderer {
  /// [_bodyLayers] has a layer for each of [FrameSnapshot.bodies], or is empty
  /// if the bodies are not drawn.
  LayeredSceneRenderer(this._holeLayer, this._bodyLayers, this._grower);

  final HoleLayer _holeLayer;
  final List<BodyLayer> _bodyLayers;
  final LayerGrower _grower;

  @override
  void paint(
    Canvas canvas,
    FrameSnapshot frame,
    ArtPixelGrid grid, {
    required List<Rect> parts,
  }) {
    final FrameSnapshot(:bodies, :camera) = frame;
    final holeOnGrid =
        frame.snappedLayerOf(Vector3.zero(), grid) ?? grid.unsnapped;
    _holeLayer
      ..set(frame, grid, drawnToSnapped: holeOnGrid.drawnToSnapped)
      ..paintBehind(canvas, frame, grid, parts: parts);
    _grower.draw(
      canvas,
      holeOnGrid,
      holeOnGrid.partsToDraw(const [Rect.largest], shownIn: parts),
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
      final bodyOnGrid =
          frame.snappedLayerOf(pose.sphere.center, grid) ?? grid.unsnapped;
      var bodyParts = bodyOnGrid.partsToDraw(
        layer.boxesOf(frame, pose, grid, bodyOnGrid: bodyOnGrid),
        shownIn: parts,
      );
      if (bodyParts.isEmpty) {
        if (!frame.config.drawsOffScreenBodies) continue;
        // Draw one pixel to compile the shader as soon as possible. The
        // body is not there, so the pixel is transparent.
        bodyParts = const [_cornerPixel];
      }
      layer.set(
        frame,
        pose,
        grid,
        drawnToSnapped: bodyOnGrid.drawnToSnapped,
        // The disk shows in front of the body too, where it turns as it does
        // around the body.
        holeSpinTime: frame.clocks.holeSpinTime,
      );
      _grower.draw(canvas, bodyOnGrid, bodyParts, layer.fragmentShader);
    }
  }
}

const _cornerPixel = Rect.fromLTWH(0, 0, 1, 1);

extension on FrameSnapshot {
  /// The layer whose anchor is at [anchor]. Null if the anchor is behind the
  /// camera.
  LayerOnGrid? snappedLayerOf(Vector3 anchor, ArtPixelGrid grid) {
    final pixel = pixelOf(anchor);
    return pixel == null ? null : grid.snap(pixel);
  }

  /// Null if [point] is behind the camera.
  Offset? pixelOf(Vector3 point) => switch (camera.project(point, screen)) {
    final pixel? => Offset(pixel.x, pixel.y),
    null => null,
  };
}
