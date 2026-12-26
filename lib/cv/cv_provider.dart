import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../telemetry/error_reporter.dart';
import 'cv.dart';
import 'load_cv.dart' if (dart.library.js_interop) 'load_cv_web.dart';

final cvProvider = FutureProvider<Cv>(
  (ref) async {
    try {
      return await loadCv();
    } on Object catch (error, stackTrace) {
      ref.read(errorReporterProvider).report(error, stackTrace);
      rethrow;
    }
  },
  // Load the CV once. Without this, Riverpod tries again after a failure, and
  // each try sends a report.
  retry: (_, _) => null,
);
