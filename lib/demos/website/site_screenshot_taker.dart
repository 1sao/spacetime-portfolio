import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../browser/take_site_screenshot.dart'
    if (dart.library.js_interop) '../../browser/take_site_screenshot_web.dart';

typedef SiteScreenshotTaker = Future<ui.Image> Function({required int maxSide});

final siteScreenshotTakerProvider = Provider<SiteScreenshotTaker>(
  (ref) => takeSiteScreenshot,
);
