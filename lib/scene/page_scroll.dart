import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../viewport/motion.dart';

final pageScrollControllerProvider = Provider<PageScrollController>((ref) {
  final controller = PageScrollController(
    isMotionReduced: () => ref.read(isMotionReducedProvider),
  );
  ref.onDispose(controller.dispose);
  return controller;
});

/// Controls page scroll offset and its animation.
class PageScrollController extends ScrollController {
  PageScrollController({required this.isMotionReduced});

  final bool Function() isMotionReduced;

  late final ValueListenable<double> pageOffset = _PageOffset(this);

  /// Null while no call to [animateTo] of this controller runs.
  ValueListenable<double?> get pendingDestination => _destination;
  final _destination = ValueNotifier<double?>(null);
  Object? _currentAnimation;

  /// With reduced motion, it jumps to [offset].
  @override
  Future<void> animateTo(
    double offset, {
    required Duration duration,
    required Curve curve,
  }) async {
    // Unlike other animations, a scroll does not automatically
    // shorten with reduced motion. So we perform a jump instead.
    if (isMotionReduced()) {
      jumpTo(offset);
      return;
    }
    final animation = _currentAnimation = Object();
    _destination.value = offset;
    try {
      await super.animateTo(offset, duration: duration, curve: curve);
    } finally {
      // Only set to null when the last animation is finished.
      if (identical(_currentAnimation, animation)) _destination.value = null;
    }
  }

  @override
  void dispose() {
    _destination.dispose();
    super.dispose();
  }
}

class _PageOffset implements ValueListenable<double> {
  _PageOffset(this._controller);

  final ScrollController _controller;

  /// Before the page lays out, it is at its top.
  @override
  double get value => _controller.hasClients ? _controller.offset : 0;

  @override
  void addListener(VoidCallback listener) => _controller.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _controller.removeListener(listener);
}
