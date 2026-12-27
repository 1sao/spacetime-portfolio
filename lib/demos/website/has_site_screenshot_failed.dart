import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../telemetry/error_reporter.dart';

final hasSiteScreenshotFailedProvider =
    NotifierProvider<SiteScreenshotFailedNotifier, bool>(
      SiteScreenshotFailedNotifier.new,
    );

/// Whether a screenshot of the site has failed in this visit. The site then
/// shows no website demo.
class SiteScreenshotFailedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void fail(Object error, StackTrace stackTrace) {
    if (state) return;
    ref.read(errorReporterProvider).report(error, stackTrace);
    state = true;
  }
}
