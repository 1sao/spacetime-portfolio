import 'scroll_script.dart';

/// A way for the scene to arrive at the Landing.
abstract interface class Arrival {
  double get durationSeconds;

  /// What to show during the arrival, which ends at [shot]. [remaining] is
  /// the eased part of the arrival that is left, from 1 to 0.
  Shot shotAt(Shot shot, {required double remaining});
}
