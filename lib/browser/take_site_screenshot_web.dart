import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import '../utils/coerce.dart';

/// Takes a screenshot of the site as it is now, and shrinks it so that no side
/// is longer than [maxSide] pixels. The caller disposes it.
Future<ui.Image> takeSiteScreenshot({required int maxSide}) async {
  // Wait for Flutter's first frame, because it adds the canvas to the page.
  await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
  await _nextFrameDrawn();
  final canvas = _siteCanvas;
  final scale = (maxSide / math.max(canvas.width, canvas.height)).coerceAtMost(
    1,
  );
  final bitmap = await web.window
      .createImageBitmap(
        canvas,
        web.ImageBitmapOptions(
          resizeWidth: (canvas.width * scale).round(),
          resizeHeight: (canvas.height * scale).round(),
          resizeQuality: 'medium',
        ),
      )
      .toDart
      .timeout(const Duration(seconds: 5));
  return ui_web.createImageFromImageBitmap(bitmap);
}

// Ask for Flutter's frame first, because the browser runs these callbacks in
// the order of the requests. Without this wait, the screenshot is empty in
// Safari and Firefox, which clear the canvas after they show a frame.
Future<void> _nextFrameDrawn() {
  final frameDrawn = Completer<void>();
  WidgetsBinding.instance.scheduleFrame();
  web.window.requestAnimationFrame(
    ((JSNumber _) => frameDrawn.complete()).toJS,
  );
  return frameDrawn.future;
}

// Look inside Flutter's own elements, because Flutter gives no access to its
// canvas. A new Flutter version can change them.
web.HTMLCanvasElement get _siteCanvas {
  final canvas = web.document
      .querySelector('flt-glass-pane')
      ?.shadowRoot
      ?.querySelector('flt-canvas-container canvas');
  if (canvas == null) throw StateError("Flutter's canvas is not on the page.");
  return canvas as web.HTMLCanvasElement;
}
