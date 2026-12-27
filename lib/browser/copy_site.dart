import 'dart:ui' as ui;

/// This version lets the app compile off the web, where the tests run.
Future<ui.Image> copySite({required int maxSide}) async =>
    throw UnsupportedError('Only the web version can copy the site.');
