import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart' show smoothStep;

import 'scroll_script.dart';
import 'station_view.dart';

/// Crossfades between stations.
final class StationCrossfade implements StationTransition {
  StationCrossfade({required StationView from, required this.toIndex})
    : assert(
        from is! StationCrossfade || !from.isFadeInProgress,
        'The scene draws at most two views.',
      ),
      _shown = from is StationCrossfade ? from._shown : from;

  final int toIndex;

  /// The view that shows fully once the fade ends.
  StationView get shown => _shown;
  StationView _shown;

  /// The view that fades out. Null outside the fade.
  StationView? _outgoing;

  /// How far the fade has gone: 0 at its start, 1 at its end. It changes
  /// at a constant speed.
  double _fadeProgress = 1;

  double get _fadedIn => smoothStep(0, 1, _fadeProgress);

  bool get isFadeInProgress => _outgoing != null;

  // The scene draws at most two views.
  @override
  bool get canChange => !isFadeInProgress;

  @override
  bool canEndAt(int index) =>
      index == toIndex ||
      _shown.canEndAt(index) ||
      (_outgoing?.canEndAt(index) ?? false);

  @override
  StationView next(int targetIndex, double seconds) {
    if (_isTurningBack(targetIndex)) {
      _turnBack();
    } else if (_isReadyToFade(targetIndex)) {
      _startFade();
    }

    if (_shown case final StationTransition shown) {
      _shown = shown.next(targetIndex, seconds);
    }
    if (_outgoing case final StationTransition outgoing) {
      _outgoing = outgoing.next(targetIndex, seconds);
    }
    _fadeProgress = math.min(1, _fadeProgress + seconds / _fadeSeconds);
    if (_fadeProgress == 1) _outgoing = null;

    final isFading = _outgoing != null || !_shown.canEndAt(targetIndex);
    return isFading ? this : _shown;
  }

  /// Whether the page is back at the view that fades out.
  bool _isTurningBack(int targetIndex) =>
      !_shown.canEndAt(targetIndex) &&
      (_outgoing?.canEndAt(targetIndex) ?? false);

  /// Whether to start fading out the shown view: the page has left it, and no
  /// other fade runs.
  bool _isReadyToFade(int targetIndex) =>
      !_shown.canEndAt(targetIndex) && !isFadeInProgress;

  /// The two views swap roles. Each one keeps its opacity, because the
  /// eased fade is symmetric.
  void _turnBack() {
    final outgoing = _outgoing!;
    _outgoing = _shown;
    _shown = outgoing;
    _fadeProgress = 1 - _fadeProgress;
  }

  void _startFade() {
    _outgoing = _shown;
    _shown = StillView(toIndex);
    _fadeProgress = 0;
  }

  @override
  Shot shot(Shot pageShot, ScrollScript script, double pageOffset) => _shown
      .shot(pageShot, script, pageOffset)
      .copyWith(
        outgoingShot: switch (_outgoing) {
          final outgoing? => (
            shot: outgoing.shot(pageShot, script, pageOffset),
            opacity: 1 - _fadedIn,
          ),
          null => null,
        },
      );
}

const _fadeSeconds = 0.35;
