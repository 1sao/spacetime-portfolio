import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart' show mix, smoothStep;

import '../scene_softness.dart';
import 'scroll_script.dart';
import 'station_view.dart';

/// Whether the scene turns soft around a crossfade.
enum CrossfadeSoftening { soft, none }

/// Crossfades between stations.
///
/// The scene turns soft, the view fades into the new one, and the scene turns
/// sharp. With [CrossfadeSoftening.none], the scene stays sharp, and the fade
/// starts without a wait.
///
/// If one crossfade leads to another, the scene stays soft until
/// all transitions are finished.
final class StationCrossfade implements StationTransition {
  StationCrossfade({
    required StationView from,
    required this.toIndex,
    required this.softening,
  }) : assert(
         from is! StationCrossfade || !from.isFadeInProgress,
         'The scene draws at most two views.',
       ),
       _shown = from is StationCrossfade ? from._shown : from,
       _softeningProgress = from is StationCrossfade
           ? from._softeningProgress
           : 0;

  final int toIndex;
  final CrossfadeSoftening softening;

  /// The view that shows fully once the fade ends.
  StationView get shown => _shown;
  StationView _shown;

  /// The view that fades out. Null outside the fade.
  StationView? _outgoing;

  /// How far the fade has gone: 0 at its start, 1 at its end. It changes
  /// at a constant speed.
  double _fadeProgress = 1;

  /// How far the scene has turned soft: 0 is not at all, 1 is as soft as a
  /// crossfade gets. It changes at a constant speed.
  double _softeningProgress;

  double get _fadedIn => smoothStep(0, 1, _fadeProgress);
  double get _softening => smoothStep(0, 1, _softeningProgress);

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

    final isFading = _outgoing != null || !_shown.canEndAt(targetIndex);
    final isSoft = isFading && softening == .soft;
    _softeningProgress =
        (_softeningProgress + (isSoft ? 1 : -1) * seconds / _softenSeconds)
            .clamp(0.0, 1.0);
    if (_shown case final StationTransition shown) {
      _shown = shown.next(targetIndex, seconds);
    }
    if (_outgoing case final StationTransition outgoing) {
      _outgoing = outgoing.next(targetIndex, seconds);
    }
    _fadeProgress = math.min(1, _fadeProgress + seconds / _fadeSeconds);
    if (_fadeProgress == 1) _outgoing = null;

    return _softeningProgress == 0 && !isFading ? _shown : this;
  }

  /// Whether the page is back at the view that fades out.
  bool _isTurningBack(int targetIndex) =>
      !_shown.canEndAt(targetIndex) &&
      (_outgoing?.canEndAt(targetIndex) ?? false);

  /// Whether the shown view should fade out, and the scene is as soft as the
  /// fade needs.
  bool _isReadyToFade(int targetIndex) =>
      !_shown.canEndAt(targetIndex) &&
      !isFadeInProgress &&
      (softening == .none || _softeningProgress == 1);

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
        softness: pageShot.softness.softenedBy(_softening),
        outgoingShot: switch (_outgoing) {
          final outgoing? => (
            shot: outgoing.shot(pageShot, script, pageOffset),
            opacity: 1 - _fadedIn,
          ),
          null => null,
        },
      );
}

extension on SceneSoftness {
  /// Softer by [fraction]: 0 is not at all, 1 is as soft as a crossfade
  /// gets.
  SceneSoftness softenedBy(double fraction) => fraction == 0
      ? this
      : SceneSoftness(
          scale: scale * mix(1, _scaleInCrossfade, fraction),
          blur: mix(blur, math.max(blur, _minBlurInCrossfade), fraction),
        );
}

/// The scene's scale in a crossfade.
const _scaleInCrossfade = 0.25;

/// The least blur's sigma in a crossfade, in the drawn scene's logical
/// pixels.
const _minBlurInCrossfade = 1.5;

const _softenSeconds = 0.15;
const _fadeSeconds = 0.35;
