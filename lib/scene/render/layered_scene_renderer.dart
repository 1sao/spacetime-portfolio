import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../space/frame_snapshot.dart';
import '../pixel_art/art_pixel_grid.dart';
import '../pixel_art/held_body_views.dart';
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
        final look = ref.watch(looksProvider.select((looks) => looks.hole));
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
    final grid = resolution.grid;
    final holeOnGrid =
        frame.snappedLayerOf(Vector3.zero(), grid) ?? grid.unsnapped;
    _holeLayer
      ..set(frame, resolution, drawnToSnapped: holeOnGrid.drawnToSnapped)
      ..paintBehind(canvas, frame, resolution, parts: parts);
    holeOnGrid.draw(
      canvas,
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
      final view = frame.config.isSnappingBodies
          ? _heldBodyViews.viewOf(index, frame, scale: resolution.scale)
          : (frame: frame, pose: bodies[index]);
      final snappedBody = frame.snappedLayerOf(
        bodies[index].sphere.center,
        grid,
        drawnFrame: view.frame,
        drawnAnchor: view.pose.sphere.center,
      );
      final bodyOnGrid = snappedBody ?? grid.unsnapped;
      final (:body, :bentRays, :bentRaysOnGrid) = layer.boxesOf(
        view,
        resolution,
        bodyOnGrid: bodyOnGrid,
        bodyFollowingHole: snappedBody == null
            ? bodyOnGrid
            : frame.followingHole(snappedBody, drawnFrame: view.frame),
      );
      final bodyParts = bodyOnGrid.partsToDraw([body], shownIn: parts);
      final bentRaysParts = bentRaysOnGrid.partsToDraw(
        bentRays,
        shownIn: parts,
      );
      if (bodyParts.isEmpty && bentRaysParts.isEmpty) continue;
      layer.set(
        view,
        resolution,
        drawnToSnapped: bodyOnGrid.drawnToSnapped,
        // The disk shows in front of the body too, where it turns as it does
        // around the body.
        holeSpinTime: frame.clocks.holeSpinTime,
      );
      bodyOnGrid.draw(canvas, bodyParts, layer.fragmentShader);
      bentRaysOnGrid.draw(canvas, bentRaysParts, layer.fragmentShader);
    }
  }
}

extension on FrameSnapshot {
  /// The layer whose anchor is at [anchor] in this frame, and at [drawnAnchor]
  /// in [drawnFrame], the frame that the layer is drawn from. Null if the hole
  /// and the bodies do not snap, or the anchor is behind the camera in one of
  /// the two frames.
  LayerOnGrid? snappedLayerOf(
    Vector3 anchor,
    ArtPixelGrid grid, {
    FrameSnapshot? drawnFrame,
    Vector3? drawnAnchor,
  }) {
    if (!config.isSnappingBodies) return null;
    final pixel = pixelOf(anchor);
    final drawnPixel = (drawnFrame ?? this).pixelOf(drawnAnchor ?? anchor);
    if (pixel == null || drawnPixel == null) return null;
    return grid.snap(pixel, drawnAnchor: drawnPixel);
  }

  /// [bodyOnGrid], moved so that the images in its bent rays stay on the
  /// hole, if the hole is in front of the camera in this frame and in
  /// [drawnFrame].
  LayerOnGrid followingHole(
    LayerOnGrid bodyOnGrid, {
    required FrameSnapshot drawnFrame,
  }) => switch ((pixelOf(Vector3.zero()), drawnFrame.pixelOf(Vector3.zero()))) {
    (final hole?, final drawnHole?) => bodyOnGrid.followingPoint(
      drawn: drawnHole,
      exact: hole,
    ),
    _ => bodyOnGrid,
  };

  /// Null if [point] is behind the camera.
  Offset? pixelOf(Vector3 point) => switch (camera.project(point, screen)) {
    final pixel? => Offset(pixel.x, pixel.y),
    null => null,
  };
}
