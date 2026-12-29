import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../utils/combined_value.dart';

/// The speed of a motion, from 0 for none to 1 for full speed. While
/// [isHeld] is true, the motion slows down to a stop. Once it is false, the
/// motion is at full speed at once.
class EasedMotionSpeed {
  EasedMotionSpeed({required this.isHeld});

  final ValueListenable<bool> isHeld;

  double get value => _value;
  var _value = 0.0;

  final _isAboveZero = ValueNotifier(false);

  late final CombinedValue<bool> isMoving = combine2(
    isHeld,
    _isAboveZero,
    (isHeld, isAboveZero) => !isHeld || isAboveZero,
  );

  void advance({required double seconds}) {
    _value = isHeld.value ? math.max(0, _value - seconds / _stopSeconds) : 1;
    _isAboveZero.value = _value > 0;
  }

  void dispose() {
    isMoving.dispose();
    _isAboveZero.dispose();
  }
}

const _stopSeconds = 1.0;
