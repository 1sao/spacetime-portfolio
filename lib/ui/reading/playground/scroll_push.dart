import 'dart:math' as math;

import '../../../utils/coerce.dart';

/// Turns one scroll into pushes for loose things that lie on the page. They
/// move as in a lift that goes with the page: a scroll down presses them to
/// the floor when it starts, and lifts them off it when it stops.
class ScrollPush {
  ScrollPush({required double startOffset}) : _lastOffset = startOffset;

  // Trackpad events come unevenly. Without this, a steady scroll shakes the
  // things.
  static const _smoothingSeconds = 0.05;
  static const _strength = 0.8;

  double _lastOffset;
  var _scrollSpeed = 0.0;
  final _upLimit = _PushLimit(maxSum: 480);
  // Press down less than up. Without this, a hard start of a scroll makes the
  // things bounce off the floor.
  final _downLimit = _PushLimit(maxSum: 140);

  /// Whether the scroll has ended, and all of its pushes were given.
  bool get isOver => _stillSeconds > 0.1 && _scrollSpeed.abs() < 10;
  var _stillSeconds = 0.0;

  /// The speed to add to the things in this frame, in logical pixels per
  /// second. Positive is down.
  double next({required double scrollOffset, required double seconds}) {
    if (seconds <= 0) return 0;
    final newSpeed = (scrollOffset - _lastOffset) / seconds;
    _stillSeconds = newSpeed == 0 ? _stillSeconds + seconds : 0;
    _lastOffset = scrollOffset;
    final speedChange =
        (newSpeed - _scrollSpeed) *
        (1 - math.exp(-seconds / _smoothingSeconds));
    _scrollSpeed += speedChange;
    final push = speedChange * _strength;
    return _downLimit.apply(push.coerceAtLeast(0), seconds) -
        _upLimit.apply((-push).coerceAtLeast(0), seconds);
  }
}

/// Limits the sum of the pushes in one direction. Without this, a long and
/// hard stop holds the things in the air.
class _PushLimit {
  _PushLimit({required this.maxSum});

  final double maxSum;

  static const _recoverySeconds = 1.0;

  var _recentSum = 0.0;

  double apply(double push, double seconds) {
    _recentSum = (_recentSum - maxSum * seconds / _recoverySeconds)
        .coerceAtLeast(0);
    final allowed = push.coerceAtMost(maxSum - _recentSum);
    _recentSum += allowed;
    return allowed;
  }
}
