import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/providers.dart';
import 'package:spacetime_portfolio/scene/framing/landing_station.dart';
import 'package:spacetime_portfolio/scene/pixel_art/art_pixel_grid.dart';
import 'package:spacetime_portfolio/scene/pixel_art/layer_grower.dart';
import 'package:spacetime_portfolio/scene/render/hole/hole_textures.dart';
import 'package:spacetime_portfolio/scene/render/layered_scene_renderer.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_detail.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_textures.dart';
import 'package:spacetime_portfolio/scene/render/looks.dart';
import 'package:spacetime_portfolio/scene/render/scene_renderer.dart';
import 'package:spacetime_portfolio/space/camera/camera.dart';
import 'package:spacetime_portfolio/space/clocks.dart';
import 'package:spacetime_portfolio/space/frame_snapshot.dart';
import 'package:spacetime_portfolio/space/station/station.dart';
import 'package:spacetime_portfolio/space/system/body.dart';
import 'package:spacetime_portfolio/space/system/body_look.dart';
import 'package:spacetime_portfolio/space/system/system.dart';
import 'package:vector_math/vector_math_64.dart' show Sphere, Vector2, Vector3;

import '../../blank_scene.dart';
import '../../drawn_pixels.dart';

void main() {
  late ProviderContainer container;
  late List<Body> bodies;
  late Camera camera;
  late _PartCountingGrower grower;

  setUp(() {
    grower = _PartCountingGrower();
    container = ProviderContainer.test(
      overrides: [
        sceneTexturesProvider.overrideWith((ref) async {
          final holeProgram = await FragmentProgram.fromAsset(
            holeTexturesAsset,
          );
          final textures = blankSceneTextures(
            hole: HoleTextures.bake(holeProgram, const HoleLook()),
            art: await ownColorTables(),
          );
          ref.onDispose(textures.dispose);
          return textures;
        }),
        layerGrowerProvider.overrideWith((ref) => grower),
      ],
    );
    bodies = container.read(bodiesBySectionProvider).values.toList();
    camera = Station.landing(
      landingFraming(
        _screen,
        focalLength: 400,
        bodies: bodies,
        floor: double.infinity,
      ),
    ).cameraAt(0);
  });

  FrameSnapshot frame(
    List<BodyPose> poses, {
    bool drawsOffScreenBodies = false,
  }) => FrameSnapshot(
    elapsedSeconds: 0,
    clocks: const Clocks(scrollTime: 0)
        .advance(bodySpinTime: 1, holeSpinTime: 1),
    screen: _screen,
    camera: camera,
    config: FrameConfig(
      skyFocalLength: 400,
      drawsOffScreenBodies: drawsOffScreenBodies,
    ),
    bodies: poses,
  );

  BodyPose outOfSight() => _poseAt(camera.position * 2);

  /// [pose] is the body at [index], and the other bodies are out of sight.
  FrameSnapshot frameWith(BodyPose pose, {int index = 0}) =>
      frame(List.filled(bodies.length, outOfSight())..[index] = pose);

  FrameSnapshot frameWithoutBodies() =>
      frame(List.filled(bodies.length, outOfSight()));

  /// Behind the disk, to the right of the hole.
  Vector3 behindDisk() {
    final inDisk = camera.right * (holeDiskOuterRadius * 0.65);
    return inDisk + (inDisk - camera.position) * 0.2;
  }

  testWidgets('the hole hides a body behind its shadow', (tester) async {
    await tester.runAsync(() async {
      final toCamera = camera.position.normalized();
      final renderer = await container.load(SceneDetail.full);
      Future<List<int>> colorsWith(FrameSnapshot frame) async {
        final pixels = await _render(renderer.paint, frame);
        final hole = camera.project(Vector3.zero(), _screen)!;
        return [
          for (var channel = 0; channel < 3; channel++)
            pixels.at(hole.x.round(), hole.y.round(), channel),
        ];
      }

      final withoutBody = await colorsWith(frameWithoutBodies());
      expect(await colorsWith(frameWith(_poseAt(toCamera * -15))), withoutBody);
      expect(
        await colorsWith(frameWith(_poseAt(toCamera * 15))),
        isNot(withoutBody),
      );
    });
  });

  testWidgets('a body in front of the hole is drawn only in its own box', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final renderer = await container.load(SceneDetail.full);
      Future<int> partCountOf(FrameSnapshot frame) async {
        grower.partCount = 0;
        await _render(renderer.paint, frame);
        return grower.partCount;
      }

      final toCamera = camera.position.normalized();
      final holePartCount = await partCountOf(frameWithoutBodies());
      expect(
        await partCountOf(frameWith(_poseAt(toCamera * 15))),
        holePartCount + 1,
      );
      expect(
        await partCountOf(frameWith(_poseAt(toCamera * -15))),
        greaterThan(holePartCount + 1),
      );
    });
  });

  testWidgets('a body outside the screen that draws to compile its shader '
      'does not change the picture', (tester) async {
    await tester.runAsync(() async {
      final renderer = await container.load(SceneDetail.full);
      Future<(int, Uint8List)> draw({
        required BodyPose pose,
        required bool drawsOffScreenBodies,
      }) async {
        grower.partCount = 0;
        final pixels = await _render(
          renderer.paint,
          frame(
            List.filled(bodies.length, pose),
            drawsOffScreenBodies: drawsOffScreenBodies,
          ),
        );
        return (grower.partCount, pixels.buffer.asUint8List());
      }

      final toCamera = camera.position.normalized();
      final poses = {
        'behind the camera': outOfSight(),
        'below the screen': _poseAt(toCamera * 15 - camera.up * 30),
      };
      for (final MapEntry(key: name, value: pose) in poses.entries) {
        final (partCount, pixels) = await draw(
          pose: pose,
          drawsOffScreenBodies: false,
        );
        final (partCountWithBodies, pixelsWithBodies) = await draw(
          pose: pose,
          drawsOffScreenBodies: true,
        );
        expect(partCountWithBodies, partCount + bodies.length, reason: name);
        expect(pixelsWithBodies, pixels, reason: name);
      }
    });
  });

  for (final look in [KeplerLook, RingedLook]) {
    int index() => bodies.indexWhere((body) => body.look.runtimeType == look);

    testWidgets('the hole bends the light of a $look behind its shadow', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final behind = _poseAt(camera.position.normalized() * -15);
        final renderer = await container.load(SceneDetail.full);
        final pixels = await _render(
          renderer.paint,
          frameWith(behind, index: index()),
        );
        final without = await _render(renderer.paint, frameWithoutBodies());
        final changedPixels = _pixels.where(
          (pixel) => pixels.red(pixel) != without.red(pixel),
        );
        expect(changedPixels.length, greaterThan(20));
      });
    });

    testWidgets('the light of the disk is in front of a $look behind the '
        'disk', (tester) async {
      await tester.runAsync(() async {
        final center = behindDisk();
        final renderer = await container.load(SceneDetail.full);
        final pixels = await _render(
          renderer.paint,
          frameWith(_poseAt(center), index: index()),
        );
        final without = await _render(renderer.paint, frameWithoutBodies());

        // The lit pixels of the disk inside the body's circle on the screen,
        // clear of the circle's edge. The body's radius is 1.
        final middle = camera.project(center, _screen)!;
        final radius =
            0.9 * camera.focalLength / camera.position.distanceTo(center);
        final litPixels = _pixels.where((pixel) {
          final (x, y) = pixel;
          return (Vector2(x + 0.5, y + 0.5) - middle).length < radius &&
              without.red(pixel) > _minLitRed;
        });
        expect(litPixels.length, greaterThan(20));
        for (final pixel in litPixels) {
          expect(
            pixels.red(pixel),
            greaterThanOrEqualTo(without.red(pixel) - _maxRedLoss),
            reason: 'at $pixel',
          );
        }
      });
    });
  }
}

BodyPose _poseAt(Vector3 center, {double radius = 1}) => BodyPose(
  sphere: Sphere.centerRadius(center, radius),
  // A Kepler planet's glow.
  reach: radius * 1.05,
  spinAxis: Vector3(0, 1, 0),
  spinAngle: 0,
);

/// The columns and rows of the screen.
Iterable<(int, int)> get _pixels sync* {
  for (var y = 0; y < _screen.height; y++) {
    for (var x = 0; x < _screen.width; x++) {
      yield (x, y);
    }
  }
}

const _minLitRed = 60;

/// The body also hides the faint light behind it.
const _maxRedLoss = 8;

const _screen = Screen(width: 900, height: 600);

class _PartCountingGrower implements LayerGrower {
  var partCount = 0;

  @override
  void draw(
    Canvas canvas,
    LayerOnGrid layer,
    List<Rect> parts,
    FragmentShader shader,
  ) {
    partCount += parts.length;
    const WholePixelGrower().draw(canvas, layer, parts, shader);
  }
}

typedef _Paint = void Function(
  Canvas canvas,
  FrameSnapshot frame,
  ArtPixelGrid grid, {
  required List<Rect> parts,
});

Future<ByteData> _render(_Paint paint, FrameSnapshot frame) {
  final size = Size(_screen.width, _screen.height);
  return drawnPixels(
    size,
    (canvas) => paint(canvas, frame, fullSizeGrid, parts: [Offset.zero & size]),
  );
}

extension on ProviderContainer {
  Future<SceneRenderer> load(SceneDetail detail) {
    final renderer = layeredSceneRendererProvider(detail);
    // Without a listener, the provider would dispose its shaders.
    listen(renderer, (_, _) {});
    return read(renderer.future);
  }
}

extension on ByteData {
  int red((int, int) pixel) => at(pixel.$1, pixel.$2, 0);

  int at(int x, int y, int channel) =>
      getUint8((y * _screen.width.toInt() + x) * 4 + channel);
}
