import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../content/site_content.dart';
import '../../telemetry/error_reporter.dart';

/// Fails if one of the images does not load.
final portraitImagesProvider = FutureProvider<PortraitImages>(
  (ref) async {
    try {
      final [photo, sky] = await Future.wait([
        _loadImage(portraitPhotoPath),
        _loadImage(portraitSkyPath),
      ]);
      return (photo: photo, sky: sky);
    } on Object catch (error, stackTrace) {
      ref.read(errorReporterProvider).report(error, stackTrace);
      rethrow;
    }
  },
  // Load the images once. Without this, Riverpod tries again after a failure,
  // and each try sends a report.
  retry: (_, _) => null,
);

typedef PortraitImages = ({ui.Image photo, ui.Image sky});

Future<ui.Image> _loadImage(String path) async =>
    decodeImageFromList(await http.readBytes(Uri(path: '/$path')));
