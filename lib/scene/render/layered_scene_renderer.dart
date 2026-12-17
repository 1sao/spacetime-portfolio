import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../space/frame_snapshot.dart';
import '../pixel_art/held_body_views.dart';
import '../pixel_art/pixel_grid.dart';
import '../pixel_art/star_layer.dart';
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
        final look = ref.watch(
          looksProvider.select((looks) => looks.hole.dimmed),
        );
        final (program, starProgram, textures, createBodyLayers) = await (
          FragmentProgram.fromAsset(holeLayerAsset),
          FragmentProgram.fromAsset(starLayerAsset),
          ref.watch(sceneTexturesProvider.future),
          ref.watch(bodyLayersFactoryProvider(detail).future),
        ).wait;
        if (!ref.mounted) {
          throw StateError('The scene was disposed while it loaded.');
        }
        // Shared by both frames of a crossfade, which draw the same bodies.
        final heldBodyViews = HeldBodyViews();
        LayeredSceneRenderer makeRenderer() {
          final holeLayer = HoleLayer(
            program,
            look,
            starProgram: starProgram,
            textures: textures,
          );
          final bodyLayers = createBodyLayers();
          ref.onDispose(() {
            holeLayer.dispose();
            for (final layer in bodyLayers) {
              layer.dispose();
            }
          });
          return LayeredSceneRenderer(holeLayer, bodyLayers, heldBodyViews);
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

/// Draws the stars, then the hole and the sky, then each body over them, the
/// farthest first. Each layer has its own shader.
class LayeredSceneRenderer implements SceneRenderer {
  /// [_bodyLayers] has a layer for each of [FrameSnapshot.bodies], or is empty
  /// if the bodies are not drawn.
  LayeredSceneRenderer(this._holeLayer, this._bodyLayers, this._heldBodyViews);

  final HoleLayer _holeLayer;
  final List<BodyLayer> _bodyLayers;
  final HeldBodyViews _heldBodyViews;

  @override
  void paint(
    Canvas canvas,
    FrameSnapshot frame,
    SceneResolution resolution, {
    required List<Rect> parts,
  }) {
    final FrameSnapshot(:bodies, :camera) = frame;
    final holePlace = resolution.placeOnGrid(
      frame,
      Vector3.zero(),
      drawnFrame: frame,
      drawnCenter: Vector3.zero(),
    );
    final holeMove = holePlace?.move ?? Offset.zero;
    final holeParts = resolution.layerParts(
      const [Rect.largest],
      parts: parts,
      move: holeMove,
    );
    _holeLayer
      ..set(frame, resolution, place: holePlace)
      ..paintBehind(canvas, frame, resolution, parts: parts);
    resolution.drawLayer(
      canvas,
      holeParts,
      _holeLayer.fragmentShader,
      move: holeMove,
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
      final view = frame.config.isSnappingBodies
          ? _heldBodyViews.viewOf(index, frame, scale: resolution.scale)
          : (frame: frame, pose: bodies[index]);
      final place = resolution.placeOnGrid(
        frame,
        bodies[index].sphere.center,
        drawnFrame: view.frame,
        drawnCenter: view.pose.sphere.center,
      );
      final (:body, :bentRays, :bentRaysMove) = layer.boxesOf(
        view,
        resolution,
        place: place,
      );
      final move = place?.move ?? Offset.zero;
      final bodyParts = resolution.layerParts([body], parts: parts, move: move);
      final bentRaysParts = resolution.layerParts(
        bentRays,
        parts: parts,
        move: bentRaysMove,
      );
      if (bodyParts.isEmpty && bentRaysParts.isEmpty) continue;
      layer.set(
        view,
        resolution,
        place: place,
        // The disk shows in front of the body too, where it turns as it does
        // around the body.
        holeSpinTime: frame.clocks.holeSpinTime,
      );
      resolution
        ..drawLayer(canvas, bodyParts, layer.fragmentShader, move: move)
        ..drawLayer(
          canvas,
          bentRaysParts,
          layer.fragmentShader,
          move: bentRaysMove,
        );
    }
  }
}

extension on HoleLook {
  static const _diskDimming = 0.9;

  // TODO: Give the bodies' layers the dimmer disk too. Until then, the hole's
  //  light in front of a body is a little brighter than the disk around it.

  /// This look with a dimmer disk, so that the brightest gas keeps its tones.
  HoleLook get dimmed => HoleLook(
    pull: pull,
    diskInnerColor: diskInnerColor,
    diskOuterColor: diskOuterColor,
    diskBrightness: diskBrightness * _diskDimming,
    glowColor: glowColor,
    tint: tint,
    contrast: contrast,
  );
}
