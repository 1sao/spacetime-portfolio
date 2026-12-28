import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/content/content.dart';
import 'package:spacetime_portfolio/providers.dart';
import 'package:spacetime_portfolio/scene/pixel_art/pixel_art.dart';
import 'package:spacetime_portfolio/scene/pixel_art/pixel_art_painting.dart';
import 'package:spacetime_portfolio/scene/render/bodies/gas_textures.dart';
import 'package:spacetime_portfolio/scene/render/hole/hole_textures.dart';
import 'package:spacetime_portfolio/scene/render/layered_scene_renderer.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_detail.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_textures.dart';
import 'package:spacetime_portfolio/scene/render/looks.dart';
import 'package:spacetime_portfolio/scene/render/scene_renderer.dart';
import 'package:spacetime_portfolio/space/camera/camera.dart';
import 'package:spacetime_portfolio/space/camera/direction_and_distance.dart';
import 'package:spacetime_portfolio/space/clocks.dart';
import 'package:spacetime_portfolio/space/frame_snapshot.dart';
import 'package:spacetime_portfolio/space/range.dart';
import 'package:spacetime_portfolio/space/rgb.dart';
import 'package:spacetime_portfolio/space/system/body.dart';
import 'package:spacetime_portfolio/space/system/body_look.dart';
import 'package:spacetime_portfolio/space/system/orbit.dart';
import 'package:spacetime_portfolio/space/system/system.dart';
import 'package:spacetime_portfolio/space/system/turbulence.dart';
import 'package:vector_math/vector_math_64.dart' show Sphere, Vector2, Vector3;

import '../../blank_scene.dart';
import '../../striped_gas_textures.dart';

void main() {
  // Pure colors, so each disk's pixels match exactly. The hole's shadow is
  // black over a white sky.
  const holeColor = Color(0xFF000000);
  const bodyColors = [
    Color(0xFFFF0000),
    Color(0xFF00FF00),
    Color(0xFF0000FF),
    Color(0xFFFF00FF),
  ];
  // The disk and the glow would cover the shadow's edge.
  const looks = Looks(
    hole: HoleLook(diskBrightness: 0, glowColor: Rgb.gray(0)),
  );
  // Large, and well off the view axis, so some disks are centered pixels
  // away from where their spheres' centers project (see _diskCenter).
  // Apart and inside the screen, so each disk is whole. Clear of the
  // lensing sphere, so the rays to each disk are straight.
  final bodies = [
    Sphere.centerRadius(Vector3(13, 2, -10), 1.8),
    Sphere.centerRadius(Vector3(-13, -3, -2), 1.4),
    Sphere.centerRadius(Vector3(2, 10, -6), 1.4),
    Sphere.centerRadius(Vector3(9, -7, -6), 1.6),
  ];
  final cameras = {
    'aimed at the hole': Camera(
      target: Vector3.zero(),
      fromTarget: const DirectionAndDistance(
        azimuth: 0.3,
        elevation: 0.14,
        distance: 84,
      ),
      focalLength: 420,
    ),
    'nearer, aimed off the center, which lands off the middle': Camera(
      target: Vector3(0, 1, 0),
      fromTarget: DirectionAndDistance.of(Vector3(28, 11, -56)),
      focalLength: 420,
      screenPoint: Vector2(0.45, 0.55),
    ),
    // Not a quarter turn, so that the view is not lined up with the
    // screen's axes.
    'rolled, with a shorter focal length': Camera(
      target: Vector3(0, 1, 0),
      fromTarget: DirectionAndDistance.of(Vector3(28, 11, -56)),
      focalLength: 300,
      screenPoint: Vector2(0.45, 0.55),
      roll: 0.6,
    ),
  };

  final disks = [
    (
      'the hole',
      Sphere.centerRadius(Vector3.zero(), holeShadowRadius),
      holeColor,
    ),
    for (final (i, body) in bodies.indexed) ('body $i', body, bodyColors[i]),
  ];

  /// The scene with [looks], a [FlatLook] of each of [bodyColors] and a white
  /// sky.
  Future<SceneRenderer> flatScene() => _renderer(
    looks,
    bodies: [for (final color in bodyColors) FlatLook(color.rgb)],
    skyColor: const Color(0xFFFFFFFF),
  );

  testWidgets('the CPU projection matches where the shader draws the hole '
      'and the bodies outside the lensing distortion', (tester) async {
    // Rendering is engine work, which the test's fake clock would stall.
    await tester.runAsync(() async {
      final renderer = await flatScene();
      for (final MapEntry(key: name, value: camera) in cameras.entries) {
        final frame = _frame(camera, bodies);
        final pixels = await _render(renderer, frame);
        _expectDisksAtProjection(
          pixels,
          camera,
          disks,
          // Allow for the snap to whole pixels, which moves a disk by up to
          // half a pixel on each axis.
          tolerance: 1,
          reason: name,
        );
      }
    });
  });

  testWidgets('in pixel art, the hole and the bodies are within an art pixel '
      'of the CPU projection', (tester) async {
    await tester.runAsync(() async {
      final renderer = await flatScene();
      for (final MapEntry(key: name, value: camera) in cameras.entries) {
        final pixels = await _renderPixelArt(renderer, _frame(camera, bodies));
        _expectDisksAtProjection(
          pixels,
          camera,
          disks,
          tolerance: artPixelSize,
          reason: name,
        );
      }
    });
  });

  testWidgets('the hole and the bodies keep their art pixels as they scroll', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final renderer = await flatScene();
      final height = _screen.height.toInt();
      for (final MapEntry(key: name, value: camera) in cameras.entries) {
        final before = await _renderPixelArt(renderer, _frame(camera, bodies));
        for (var pixels = 1; pixels < artPixelSize; pixels++) {
          final after = await _renderPixelArt(
            renderer,
            _frame(camera.scrolledBy(pixels), bodies),
          );
          expect(
            after.rows(0, height - pixels),
            before.rows(pixels, height),
            reason: '$name, scrolled by $pixels pixels',
          );
        }
      }
    });
  });

  testWidgets('a body inside the lensing sphere is drawn', (tester) async {
    await tester.runAsync(() async {
      final renderer = await flatScene();
      // Between the camera and the hole, so each ray to it enters the
      // sphere first.
      final camera = cameras['aimed at the hole']!;
      final inside = Sphere.centerRadius(
        camera.position.normalized() * (holeLensingRadius - 2.5),
        1,
      );
      final pixels = await _render(
        renderer,
        _frame(camera, [inside, ...bodies.skip(1)]),
      );
      expect(_centroid(pixels, _screen, bodyColors[0]), isNotNull);
    });
  });

  testWidgets('a body behind the camera has no mirror image at the edge of '
      'the shadow', (tester) async {
    await tester.runAsync(() async {
      final renderer = await flatScene();
      // Close up, so that the mirror image would be wider than a pixel.
      final camera = Camera(
        target: Vector3.zero(),
        fromTarget: cameras['aimed at the hole']!.fromTarget,
        focalLength: 6000,
      );
      final behind = Sphere.centerRadius(camera.position * 1.5, 20);
      final pixels = await _render(
        renderer,
        _frame(camera, [behind, ...bodies.skip(1)]),
      );
      expect(_centroid(pixels, _screen, bodyColors[0]), isNull);
    });
  });

  for (final look in const <BodyLook>[KeplerLook(), RingedLook()]) {
    testWidgets('the main light lights a ${look.runtimeType} in front of the '
        'hole', (tester) async {
      await tester.runAsync(() async {
        final planet = Sphere.centerRadius(Vector3(0, 0, 14), 2);
        final camera = Camera.lookingAt(
          planet.center,
          from: planet.center + Vector3(8, 0, 12),
          focalLength: 420,
        );
        Future<List<int>> drawWith(Lighting lighting) async {
          final renderer = await _renderer(
            Looks(lighting: lighting),
            bodies: [look],
          );
          final pixels = await _render(renderer, _frame(camera, [planet]));
          return [for (final pixel in _screen.pixels) pixels.redAt(pixel)];
        }

        final lit = await drawWith(const Lighting());
        // With this range, the main light is off at every phase.
        final unlit = await drawWith(
          const Lighting(eclipsePhases: Range(-2, -1)),
        );
        final litPixels = [
          for (final (i, red) in lit.indexed)
            if (red > unlit[i] + 20) i,
        ];
        expect(litPixels.length, greaterThan(200));
      });
    });
  }

  for (final flow in GasFlow.values) {
    group('the ${flow.name}', () {
      /// The red of each pixel of a planet that has turned by [spinAngle].
      Future<List<int>> draw({
        required double spinAngle,
        required double maxFlowLength,
      }) async {
        final planet = Sphere.centerRadius(Vector3(0, 0, 14), 2);
        final camera = Camera.lookingAt(
          planet.center,
          from: planet.center + Vector3(8, 0, 12),
          focalLength: 420,
        );
        final gasTextures = stripedGasTextures(flow);
        final turbulence = Turbulence(
          flow: flow,
          maxBandShift: 0,
          contrast: 1,
          maxFlowLength: maxFlowLength,
          flowCyclesPerTurn: 0.25,
        );
        final renderer = await _renderer(
          const Looks(),
          bodies: [RingedLook(turbulence: turbulence)],
          gasTextures: gasTextures,
        );
        final pixels = await _render(
          renderer,
          _frame(camera, [planet], spinAngle: spinAngle),
        );
        return [for (final pixel in _screen.pixels) pixels.redAt(pixel)];
      }

      testWidgets('turn with the planet', (tester) async {
        await tester.runAsync(() async {
          final start = await draw(spinAngle: 0, maxFlowLength: 0);
          final fullTurn = await draw(spinAngle: 2 * math.pi, maxFlowLength: 0);
          expect(fullTurn, start);

          // The bright half is mostly behind the planet after a quarter turn,
          // and mostly in view after three quarters.
          final quarterTurn = await draw(
            spinAngle: math.pi / 2,
            maxFlowLength: 0,
          );
          final threeQuarterTurn = await draw(
            spinAngle: math.pi * 3 / 2,
            maxFlowLength: 0,
          );
          expect(threeQuarterTurn.totalRed, greaterThan(quarterTurn.totalRed));
        });
      });

      testWidgets('flow while the planet turns', (tester) async {
        await tester.runAsync(() async {
          // A full turn is a quarter of the flow's cycle.
          const quarterTurn = math.pi / 2;
          final start = await draw(spinAngle: quarterTurn, maxFlowLength: 0.5);
          final turnLater = await draw(
            spinAngle: quarterTurn + 2 * math.pi,
            maxFlowLength: 0.5,
          );
          expect(
            start.countChangedIn(turnLater),
            greaterThan(_minChangedPixels),
          );
        });
      });
    });
  }

  // A planet's glow is transparent. The disk behind it must look the same as
  // without the planet.
  group("the disk's light shows through a planet's glow", () {
    /// Draws the scene with [planet] and with the planet out of sight, and
    /// compares them along the planet's glow.
    Future<void> expectSeenThroughGlow(
      Camera camera,
      Sphere planet, {
      required Sphere behind,
    }) async {
      final renderer = await _renderer(
        const Looks(
          lighting: Lighting(direct: Rgb.gray(0), ambient: Rgb.gray(0)),
          hole: HoleLook(diskBrightness: 2),
        ),
        bodies: const [
          KeplerLook(air: Rgb.gray(0), glare: Rgb.gray(0)),
          FlatLook(Rgb.gray(0)),
        ],
      );
      final outOfSight = Sphere.centerRadius(camera.position * 2, 1);
      final withPlanet = await _render(
        renderer,
        _frame(camera, [planet, behind]),
      );
      final without = await _render(
        renderer,
        _frame(camera, [outOfSight, behind]),
      );

      var litPixels = 0;
      for (final pixel in _screen.pixels) {
        final toCenter = planet.center - camera.position;
        final ray = camera.rayThrough(pixel, _screen);
        final missInRadii =
            (toCenter - ray * toCenter.dot(ray)).length / planet.radius;
        // Only the middle of the glow, away from the planet's edge.
        if (missInRadii < 1.015 || missInRadii > 1.035) continue;
        final expected = without.redAt(pixel);
        if (expected < _dimRed) continue;
        litPixels++;
        expect(
          withPlanet.redAt(pixel),
          closeTo(expected, _glowRed),
          reason: 'at $pixel',
        );
      }
      expect(litPixels, greaterThan(20), reason: 'the disk is behind the glow');
    }

    testWidgets('with another body behind the disk', (tester) async {
      await tester.runAsync(() async {
        final camera = Camera(
          target: Vector3(0, 0, 5),
          fromTarget: const DirectionAndDistance(
            azimuth: 0,
            elevation: 0.5,
            distance: 40,
          ),
          focalLength: 420,
        );
        final toCamera = camera.fromTarget.toVector3();
        await expectSeenThroughGlow(
          camera,
          Sphere.centerRadius(camera.target + toCamera * 0.2, 5),
          behind: Sphere.centerRadius(toCamera * -1.5, 40),
        );
      });
    });

    testWidgets('with the disk on both sides of the planet', (tester) async {
      await tester.runAsync(() async {
        // Low over the disk, so that each ray goes through much of it.
        final camera = Camera(
          target: Vector3(8.6, 0, 0),
          fromTarget: const DirectionAndDistance(
            azimuth: 0,
            elevation: 0.02,
            distance: 30,
          ),
          focalLength: 3000,
        );
        await expectSeenThroughGlow(
          camera,
          Sphere.centerRadius(camera.target, 0.9),
          behind: Sphere.centerRadius(camera.position * 3, 1),
        );
      });
    });
  });
}

extension on List<int> {
  int get totalRed => reduce((total, red) => total + red);

  /// How many pixels are clearly different in [other].
  int countChangedIn(List<int> other) => indexed.where((pixel) {
    final (i, red) = pixel;
    return (red - other[i]).abs() > _minRedChange;
  }).length;
}

/// With fewer changed pixels than this, nothing has clearly moved.
const _minChangedPixels = 50;

/// Pixels whose red differs by this or less look the same.
const _minRedChange = 20;

/// Pixels with less red than this are not compared.
const _dimRed = 60;

/// How much red the glow itself can add.
const _glowRed = 8;

/// The full scene with [looks] and a body of each of [bodies], over a sky of
/// [skyColor]. [gasTextures] are the gas flows of a [RingedLook]; without
/// them, a ringed planet's gas is blank.
Future<SceneRenderer> _renderer(
  Looks looks, {
  required List<BodyLook> bodies,
  GasTextures? gasTextures,
  Color skyColor = const Color(0xFF000000),
}) async {
  final holeTextures = HoleTextures.bake(
    await FragmentProgram.fromAsset(holeTexturesAsset),
    looks.hole,
  );
  final ids = SectionId.values.sublist(0, bodies.length);
  final container = ProviderContainer.test(
    overrides: [
      looksProvider.overrideWithValue(looks),
      sectionsProvider.overrideWithValue([
        for (final id in ids) Section(id: id, title: id.name),
      ]),
      bodiesProvider.overrideWithValue({
        for (final (i, look) in bodies.indexed) ids[i]: _bodyWith(look),
      }),
      // Give a sky of one color, and art colors that keep each color, so that
      // a test sees the scene's own colors.
      sceneTexturesProvider.overrideWith((ref) async {
        final textures = blankSceneTextures(
          gas: gasTextures,
          hole: holeTextures,
          skyColor: skyColor,
          art: await ownColorTables(),
        );
        ref.onDispose(textures.dispose);
        return textures;
      }),
    ],
  );
  final renderer = layeredSceneRendererProvider(SceneDetail.full);
  // Without a listener, the provider would dispose its shaders.
  container.listen(renderer, (_, _) {});
  return container.read(renderer.future);
}

/// Only the look counts: each frame gives the body's place.
Body _bodyWith(BodyLook look) => Body(
  orbit: Orbit(start: Vector3(10, 0, 0), tilt: 0),
  radius: 1,
  spinRate: 0,
  obliquity: 0,
  look: look,
  cameraDistanceInRadii: 10,
);

// Not square, so swapped width and height would show.
const _screen = Screen(width: 400, height: 250);

FrameSnapshot _frame(
  Camera camera,
  List<Sphere> bodies, {
  double spinAngle = 0,
}) => FrameSnapshot(
  elapsedSeconds: 0,
  clocks: const Clocks(scrollTime: 0),
  screen: _screen,
  camera: camera,
  config: FrameConfig(skyFocalLength: camera.focalLength),
  bodies: [
    for (final sphere in bodies)
      BodyPose(
        sphere: sphere,
        reach: sphere.radius,
        spinAxis: Vector3(0, 1, 0),
        spinAngle: spinAngle,
      ),
  ],
);

/// Expects each of [disks] drawn within [tolerance] pixels of its projection
/// by [camera].
void _expectDisksAtProjection(
  ByteData pixels,
  Camera camera,
  List<(String, Sphere, Color)> disks, {
  required double tolerance,
  required String reason,
}) {
  for (final (disk, sphere, color) in disks) {
    final drawn = _centroid(
      pixels,
      _screen,
      color,
      // The hole is drawn inside the lensing sphere.
      straightTo: disk == 'the hole' ? null : (camera, sphere),
    );
    final expected = _diskCenter(camera, sphere, _screen);
    expect(drawn, isNotNull, reason: '$reason: $disk is drawn');
    expect(expected, isNotNull, reason: '$reason: $disk is in front');
    expect(
      drawn!.distanceTo(expected!),
      lessThan(tolerance),
      reason: '$reason: $disk at $drawn, expected at $expected',
    );
  }
}

/// [frame] drawn as the site draws it, at a pixel ratio of 1.
Future<ByteData> _renderPixelArt(
  SceneRenderer renderer,
  FrameSnapshot frame,
) async {
  final screen = frame.screen;
  final size = Size(screen.width, screen.height);
  final recorder = PictureRecorder();
  renderer.paintPixelArt(
    Canvas(recorder),
    size,
    frame,
    pixelRatio: 1,
    hiddenRects: const [],
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    screen.width.toInt(),
    screen.height.toInt(),
  );
  picture.dispose();
  final pixels = await image.toByteData();
  image.dispose();
  return pixels!;
}

Future<ByteData> _render(SceneRenderer renderer, FrameSnapshot frame) async {
  final screen = frame.screen;
  final recorder = PictureRecorder();
  // The sky is one color, so the pixel ratio does not change the picture.
  renderer.paint(
    Canvas(recorder),
    frame,
    fullSizeGrid,
    parts: [Rect.fromLTWH(0, 0, screen.width, screen.height)],
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    screen.width.toInt(),
    screen.height.toInt(),
  );
  picture.dispose();
  final pixels = await image.toByteData();
  image.dispose();
  return pixels!;
}

/// Where the center of [sphere]'s disk lands in [screen], in pixels, or
/// null if the sphere's center is behind the camera.
///
/// Perspective draws a sphere off the view axis as an ellipse, centered
/// farther out than [Camera.project] puts the sphere's center. If that
/// center is θ off the axis and the sphere spans α either side of it, its
/// edges land focalLength · tan(θ ± α) from where the view axis lands, and the
/// ellipse's center is midway between them. For radius r at distance d,
/// sin α = r / d, and the midpoint works out at d² / (d² − r² sec² θ) times
/// the projected center's focalLength · tan θ.
Vector2? _diskCenter(Camera camera, Sphere sphere, Screen screen) {
  final projected = camera.project(sphere.center, screen);
  if (projected == null) return null;
  final axis = camera.targetPixel(screen);
  final off = projected - axis;
  final d2 = sphere.center.distanceToSquared(camera.position);
  // tan θ is the projected center's distance from the axis over focalLength.
  final sec2 = 1 + off.length2 / (camera.focalLength * camera.focalLength);
  return axis + off * (d2 / (d2 - sphere.radius * sphere.radius * sec2));
}

/// The mean of the centers of the pixels drawn in [color], or null if
/// there are none. With [straightTo], only the pixels whose straight rays
/// from the camera reach the sphere before the lensing sphere count: the
/// bent rays can show images of the bodies around the hole.
Vector2? _centroid(
  ByteData pixels,
  Screen screen,
  Color color, {
  (Camera, Sphere)? straightTo,
}) {
  int byte(double channel) => (channel * 255).round();
  final (r, g, b) = (byte(color.r), byte(color.g), byte(color.b));
  final width = screen.width.toInt();

  final sum = Vector2.zero();
  var count = 0;
  for (var i = 0; i < pixels.lengthInBytes; i += 4) {
    if (pixels.getUint8(i) == r &&
        pixels.getUint8(i + 1) == g &&
        pixels.getUint8(i + 2) == b) {
      final index = i ~/ 4;
      final pixel = Vector2(index % width + 0.5, index ~/ width + 0.5);
      if (straightTo case (final camera, final sphere)
          when !camera.reachesFirst(sphere, pixel, screen)) {
        continue;
      }
      sum.add(pixel);
      count++;
    }
  }
  return count == 0 ? null : sum / count.toDouble();
}

extension on Camera {
  /// This camera with its picture moved up by [pixels].
  Camera scrolledBy(int pixels) => Camera(
    target: target,
    fromTarget: fromTarget,
    focalLength: focalLength,
    screenPoint: screenPoint - Vector2(0, pixels / _screen.height),
    roll: roll,
  );

  /// Whether the straight ray through [pixel] meets [sphere] before the
  /// lensing sphere.
  bool reachesFirst(Sphere sphere, Vector2 pixel, Screen screen) {
    final direction = rayThrough(pixel, screen);
    double? entry(Vector3 center, double radius) {
      final along = (center - position).dot(direction);
      final miss2 = (center - position).length2 - along * along;
      if (along <= 0 || miss2 >= radius * radius) return null;
      return along - math.sqrt(radius * radius - miss2);
    }

    final hit = entry(sphere.center, sphere.radius);
    final bend = entry(Vector3.zero(), holeLensingRadius);
    return hit != null && (bend == null || hit < bend);
  }
}

extension on Screen {
  /// The center of each pixel.
  Iterable<Vector2> get pixels sync* {
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        yield Vector2(x + 0.5, y + 0.5);
      }
    }
  }
}

extension on ByteData {
  int redAt(Vector2 pixel) =>
      getUint8((pixel.y.floor() * _screen.width.toInt() + pixel.x.floor()) * 4);

  /// The colors of the pixel rows from [start] up to [end], without [end].
  Uint32List rows(int start, int end) {
    final width = _screen.width.toInt();
    return buffer.asUint32List().sublist(start * width, end * width);
  }
}

extension on Color {
  Rgb get rgb => Rgb(r, g, b);
}
