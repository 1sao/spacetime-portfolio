import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../content/site_content.dart';
import '../../telemetry/error_reporter.dart';

final portraitPhotoProvider = FutureProvider<ui.Image>(
  (ref) async {
    try {
      return await decodeImageFromList(
        await http.readBytes(Uri(path: '/$portraitPhotoPath')),
      );
    } on Object catch (error, stackTrace) {
      ref.read(errorReporterProvider).report(error, stackTrace);
      rethrow;
    }
  },
  // Load the photo once. Without this, Riverpod tries again after a failure,
  // and each try sends a report.
  retry: (_, _) => null,
);
