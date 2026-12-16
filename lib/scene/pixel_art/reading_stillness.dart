import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../framing/scroll_script_provider.dart';
import '../page_scroll.dart';
import 'pixel_art.dart';

final readingStillnessProvider = Provider.autoDispose<ReadingStillness>((ref) {
  final stillness = ReadingStillness(
    ref.watch(pageScrollControllerProvider),
    canHold: () => ref.read(pixelArtProvider) != null,
    isOnLanding: (pageOffset) => ref
        .read(scrollScriptProvider)
        .shotAt(pageOffset, spinDrift: 0)
        .station
        .isLanding,
  );
  // Pixel art that is turned on or off changes whether the scene can hold.
  ref.listen(pixelArtProvider, (_, _) => stillness.restart());
  ref.onDispose(stillness.dispose);
  return stillness;
});

/// Whether the camera and the bodies of pixel art hold still because the
/// visitor reads a section: the page shows no Landing and has not scrolled for
/// a moment. The stars still twinkle.
class ReadingStillness {
  ReadingStillness(
    this._scroll, {
    required this._canHold,
    required this._isOnLanding,
  }) {
    _scroll.pageOffset.addListener(restart);
    restart();
  }

  static const _settleTime = Duration(milliseconds: 800);

  final PageScrollController _scroll;
  final bool Function() _canHold;
  final bool Function(double pageOffset) _isOnLanding;
  final _isHeld = ValueNotifier(false);
  Timer? _timer;

  /// Whether the camera's sway and the bodies' spin stay as they are.
  ValueListenable<bool> get isHeld => _isHeld;

  /// Lets the scene move, and waits for the page to be still again.
  void restart() {
    _timer?.cancel();
    _isHeld.value = false;
    if (_canHold()) _timer = Timer(_settleTime, _settle);
  }

  void _settle() {
    if (_isOnLanding(_scroll.pageOffset.value)) return;
    _isHeld.value = true;
  }

  void dispose() {
    _timer?.cancel();
    _scroll.pageOffset.removeListener(restart);
    _isHeld.dispose();
  }
}
