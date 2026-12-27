import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../telemetry/error_reporter.dart';

final hasSiteCopyFailedProvider =
    NotifierProvider<SiteCopyFailedNotifier, bool>(SiteCopyFailedNotifier.new);

/// Whether a copy of the site has failed in this visit. The site then shows no
/// website demo.
class SiteCopyFailedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void fail(Object error, StackTrace stackTrace) {
    if (state) return;
    ref.read(errorReporterProvider).report(error, stackTrace);
    state = true;
  }
}
