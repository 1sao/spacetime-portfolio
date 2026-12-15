import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../framing/scroll_script_provider.dart';
import '../page_scroll.dart';
import '../render/loading/scene_textures.dart';
import 'pixel_art.dart';

/// How the scene moves while the visitor reads a section and does not scroll.
enum ReadingMotion {
  /// The camera sways and the bodies turn.
  full,

  /// The camera and the bodies hold still. The stars still twinkle.
  held,

  /// The scene's clock stops, so nothing moves and no frame is drawn.
  stopped,
}

final readingStillnessProvider = Provider.autoDispose<ReadingStillness>((ref) {
  final stillness = ReadingStillness(
    ref.watch(pageScrollControllerProvider),
    motion: () => ref.read(pixelArtProvider)?.readingMotion ?? .full,
    isOnLanding: (pageOffset) => ref
        .read(scrollScriptProvider)
        .shotAt(pageOffset, spinDrift: 0)
        .station
        .isLanding,
    isSkyBusy: () =>
        ref.read(sceneTexturesProvider).value?.sky.pixelSky.isBusy ?? true,
  );
  // A new look can draw a new sky, which shows only in a later frame.
  ref.listen(pixelArtProvider, (_, _) => stillness.restart());
  ref.onDispose(stillness.dispose);
  return stillness;
});

/// Whether the scene holds still, as [ReadingMotion] says, because the visitor
/// reads a section: the page shows no Landing and has not scrolled for a
/// moment.
class ReadingStillness {
  ReadingStillness(
    this._scroll, {
    required this._motion,
    required this._isOnLanding,
    required this._isSkyBusy,
  }) {
    _scroll.pageOffset.addListener(restart);
    restart();
  }

  static const _settleTime = Duration(milliseconds: 800);

  final PageScrollController _scroll;
  final ReadingMotion Function() _motion;
  final bool Function(double pageOffset) _isOnLanding;
  final bool Function() _isSkyBusy;
  final _isHeld = ValueNotifier(false);
  final _isClockStopped = ValueNotifier(false);
  Timer? _timer;

  /// Whether the camera's sway and the bodies' spin stay as they are.
  ValueListenable<bool> get isHeld => _isHeld;

  /// Whether the scene's clock stops.
  ValueListenable<bool> get isClockStopped => _isClockStopped;

  /// Lets the scene move, and waits for the page to be still again.
  void restart() {
    _timer?.cancel();
    _isHeld.value = false;
    _isClockStopped.value = false;
    if (_motion() != .full) _timer = Timer(_settleTime, _settle);
  }

  void _settle() {
    if (_isOnLanding(_scroll.pageOffset.value)) return;
    _isHeld.value = true;
    if (_motion() != .stopped) return;
    // Wait for the sky, because it shows only in a frame drawn after it.
    if (_isSkyBusy()) {
      _timer = Timer(_settleTime, _settle);
      return;
    }
    _isClockStopped.value = true;
  }

  void dispose() {
    _timer?.cancel();
    _scroll.pageOffset.removeListener(restart);
    _isHeld.dispose();
    _isClockStopped.dispose();
  }
}
