import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../telemetry/error_reporter.dart';
import 'site_screenshot_taker.dart';

final siteScreenshotProvider =
    AsyncNotifierProvider.autoDispose<SiteScreenshotNotifier, ui.Image>(
      SiteScreenshotNotifier.new,
      retry: (_, _) => null,
    );

/// The latest screenshot of the site. After one fails, takes no more.
///
/// The notifier disposes a screenshot when it has a newer one, so clone it to
/// keep it longer.
class SiteScreenshotNotifier extends AsyncNotifier<ui.Image> {
  static const _maxSide = 1280;

  ui.Image? _latest;
  bool _isTaking = false;

  @override
  Future<ui.Image> build() {
    ref.onDispose(() => _latest?.dispose());
    return _take();
  }

  Future<void> renew() async {
    if (_isTaking || state.hasError) return;
    final old = _latest;
    final result = await AsyncValue.guard(_take);
    if (!ref.mounted) return;
    state = result;
    if (result.hasValue) old?.dispose();
  }

  Future<ui.Image> _take() async {
    _isTaking = true;
    try {
      final takeSiteScreenshot = ref.read(siteScreenshotTakerProvider);
      final screenshot = await takeSiteScreenshot(maxSide: _maxSide);
      if (ref.mounted) {
        _latest = screenshot;
      } else {
        screenshot.dispose();
      }
      return screenshot;
    } on Object catch (error, stackTrace) {
      if (ref.mounted) {
        ref.read(errorReporterProvider).report(error, stackTrace);
      }
      rethrow;
    } finally {
      _isTaking = false;
    }
  }
}
