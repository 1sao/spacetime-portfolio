import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

final errorReporterProvider = Provider<ErrorReporter>(
  (ref) => const ErrorReporter(),
);

/// Reports to Sentry an [Error] or an [Exception] that the app catches.
class ErrorReporter {
  const ErrorReporter();

  void report(Object error, StackTrace stackTrace) =>
      unawaited(Sentry.captureException(error, stackTrace: stackTrace));
}
