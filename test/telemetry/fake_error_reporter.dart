import 'package:spacetime_portfolio/telemetry/error_reporter.dart';

/// Keeps the reported errors, in order.
class FakeErrorReporter implements ErrorReporter {
  final errors = <Object>[];

  @override
  void report(Object error, StackTrace stackTrace) => errors.add(error);
}
