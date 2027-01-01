import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:spacetime_portfolio/app.dart';
import 'package:spacetime_portfolio/demos/website/site_screenshot_taker.dart';
import 'package:spacetime_portfolio/router.dart';
import 'package:spacetime_portfolio/scene/framing/scroll_script_provider.dart';
import 'package:spacetime_portfolio/scene/render/layered_scene_renderer.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_detail.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_textures.dart';
import 'package:spacetime_portfolio/ui/reading/portrait_photo.dart';
import 'package:spacetime_portfolio/viewport/lifecycle_resumed.dart';

import 'blank_scene.dart';
import 'fake_bodies.dart';

/// A desktop browser window, in logical pixels: the sections show as panels.
const wideWindow = Size(1280, 800);

/// A phone held upright, in logical pixels: the sections show as cards.
const narrowWindow = Size(390, 844);

/// While the app is resumed, the scene moves for a moment after a scroll in a
/// section. The page settles only after that.
/// With [loadsBlankScene], the scene's shader reads blank images: baking the
/// real ones on the test's CPU takes seconds.
Future<void> pumpApp(
  WidgetTester tester, {
  String firstUrl = '/',
  Size window = wideWindow,
  bool fakeBodies = true,
  bool loadsBlankScene = false,
  bool isLifecycleResumed = false,
  List<Override> overrides = const [],
}) async {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = window;
  // The test binding sets this value back to `/` before each widget test.
  tester.binding.platformDispatcher.defaultRouteNameTestValue = firstUrl;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        loadsBlankScene
            ? sceneTexturesProvider.overrideWith(_loadBlankScene)
            : sceneNeverLoads,
        _siteScreenshotNeverLoads,
        _portraitPhotoNeverLoads,
        isLifecycleResumedProvider.overrideWithBuild(
          (_, _) => isLifecycleResumed,
        ),
        if (fakeBodies) ...fakeOverrides,
        ...overrides,
      ],
      child: const App(),
    ),
  );
}

/// Pumps the app until the arrival is over, so the reading screen is in place.
Future<void> pumpArrivedApp(
  WidgetTester tester, {
  Size window = wideWindow,
}) async {
  await pumpApp(tester, window: window, loadsBlankScene: true);
  await tester.loadScene();
  await tester.pumpAndSettle();
}

final sceneNeverLoads = sceneTexturesProvider.overrideWith(
  (ref) => Completer<SceneTextures>().future,
);

// Keep the site's screenshot waiting. Without this, it fails outside a browser,
// so the page gets shorter during the test.
final _siteScreenshotNeverLoads = siteScreenshotTakerProvider.overrideWithValue(
  ({required maxSide}) => Completer<ui.Image>().future,
);

// Keep the photo waiting. Without this, it fails to load, so the portrait goes
// during the test.
final _portraitPhotoNeverLoads = portraitPhotoProvider.overrideWith(
  (ref) => Completer<ui.Image>().future,
);

/// The app's state and loading, for a test that [pumpApp] started.
extension AppState on WidgetTester {
  /// Loads the scene in real time. In the test's fake time, its shaders never
  /// finish loading.
  Future<void> loadScene() => runAsync(
    () =>
        container().read(layeredSceneRendererProvider(SceneDetail.full).future),
  );

  double get landingEnd =>
      container().read(scrollScriptProvider).landingEndScrollOffset;

  Uri get currentUrl =>
      container().read(routerProvider).routerDelegate.currentConfiguration.uri;
}

Future<SceneTextures> _loadBlankScene(Ref ref) async {
  final textures = blankSceneTextures();
  ref.onDispose(textures.dispose);
  return textures;
}
