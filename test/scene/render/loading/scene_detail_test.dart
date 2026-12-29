import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/frame_loop.dart';
import 'package:spacetime_portfolio/scene/render/layered_scene_renderer.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_detail.dart';
import 'package:spacetime_portfolio/scene/render/loading/shader_precompiler.dart';
import 'package:spacetime_portfolio/scene/render/scene_renderer_provider.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../../pump_app.dart';

void main() {
  testWidgets('the bodies are drawn when they are compiled, and the arrival '
      'waits for them', (tester) async {
    final precompiler = _SlowShaderPrecompiler();
    await pumpApp(
      tester,
      fakeBodies: false,
      loadsBlankScene: true,
      overrides: [shaderPrecompilerProvider.overrideWithValue(precompiler)],
    );
    final container = tester.container();
    SceneDetail detail() => container.read(sceneDetailProvider);
    Vector3 cameraForward() =>
        container.read(frameSnapshotListenableProvider).value.camera.forward;
    // The shaders load outside the test's fake time.
    Future<void> load(SceneDetail detail) async {
      await tester.runAsync(
        () => container.read(layeredSceneRendererProvider(detail).future),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }

    await load(SceneDetail.hole);
    final atStart = cameraForward();
    await tester.pump(const Duration(seconds: 1));
    expect(detail(), SceneDetail.hole, reason: 'not compiled');
    expect(cameraForward(), atStart, reason: 'waiting for the bodies');

    precompiler.fullCompile.complete();
    await tester.pump();
    await load(SceneDetail.full);
    expect(detail(), SceneDetail.full);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 500));
    expect(cameraForward(), isNot(atStart), reason: 'arriving');
    await tester.pumpAndSettle();
  });

  testWidgets('if the bodies fail to load, the arrival plays with the hole '
      'alone', (tester) async {
    final precompiler = _SlowShaderPrecompiler()..fullCompile.complete();
    await pumpApp(
      tester,
      fakeBodies: false,
      loadsBlankScene: true,
      overrides: [
        shaderPrecompilerProvider.overrideWithValue(precompiler),
        layeredSceneRendererProvider(SceneDetail.full)
            .overrideWith((ref) => throw Exception('No shaders.')),
      ],
    );
    final container = tester.container();
    Vector3 cameraForward() =>
        container.read(frameSnapshotListenableProvider).value.camera.forward;
    await tester.runAsync(
      () =>
          container.read(layeredSceneRendererProvider(SceneDetail.hole).future),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final atStart = cameraForward();
    // The clock's first tick has no time, and the arrival starts at the next.
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 500));

    expect(container.read(sceneDetailProvider), SceneDetail.full);
    expect(
      container.read(sceneRendererProvider).value,
      same(
        container.read(layeredSceneRendererProvider(SceneDetail.hole)).value,
      ),
    );
    expect(cameraForward(), isNot(atStart));
    await tester.pumpAndSettle();
  });
}

class _SlowShaderPrecompiler implements ShaderPrecompiler {
  final fullCompile = Completer<void>();

  @override
  bool get drawsHoleFirst => true;

  @override
  Future<void> whenCompiled(SceneDetail detail) => switch (detail) {
    SceneDetail.hole => Future.value(),
    SceneDetail.full => fullCompile.future,
  };
}
