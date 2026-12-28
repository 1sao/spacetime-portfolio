import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../scene/render/loading/scene_detail.dart';
import '../../scene/render/loading/scene_shown.dart';
import '../../scene/render/scene_renderer_provider.dart';

/// Draws an image once, in the scene's first frame. The browser then compiles
/// the shaders that the image needs while the loading notice still shows, not
/// when the page first needs them.
///
/// It shows the image as a dot of one logical pixel. Place it under the scene,
/// which hides the dot.
class WarmUpDot extends HookConsumerWidget {
  const WarmUpDot({super.key, required this.drawImage});

  final ui.Image Function(Size windowSize, {required double pixelRatio})
  drawImage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final windowSize = MediaQuery.sizeOf(context);
    final isFirstSceneFrame =
        !ref.watch(sceneRendererProvider).isLoading &&
        !ref.watch(isSceneShownProvider(SceneDetail.hole));
    // Off the web, shaders are compiled with the app.
    final isNeeded = kIsWeb && isFirstSceneFrame && !windowSize.isEmpty;
    final image = useMemoized(
      () => isNeeded
          ? drawImage(
              windowSize,
              pixelRatio: MediaQuery.devicePixelRatioOf(context),
            )
          : null,
      [isNeeded],
    );
    useEffect(() => image?.dispose, [image]);
    return RawImage(image: image, width: 1, height: 1, filterQuality: .none);
  }
}
