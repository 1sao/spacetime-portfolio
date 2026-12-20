import 'arrival.dart';
import 'scroll_script.dart';

/// The scene starts under a cover in the loading notice's color, and the
/// cover leaves art pixel by art pixel.
class LoadingCoverArrival implements Arrival {
  const LoadingCoverArrival();

  @override
  double get durationSeconds => 1.6;

  @override
  Shot shotAt(Shot shot, {required double remaining}) =>
      shot.copyWith(loadingCoverOpacity: remaining);
}
