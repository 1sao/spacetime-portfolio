import 'package:flutter/foundation.dart';

import '../../utils/combined_value.dart';
import 'scroll_script.dart';
import 'shot_decorator.dart';
import 'station_view.dart';

/// Shows a still view of the page's station. When the station changes, it
/// plays the transition that [transitionFor] gives.
class StationChangeShotDecorator implements ShotDecorator {
  StationChangeShotDecorator(this.inputs, {required this.transitionFor});

  final ValueListenable<StationChangeInputs> inputs;
  final StationTransitionFor transitionFor;

  final _view = ValueNotifier<StationView?>(null);

  @override
  late final CombinedValue<bool> isTickNeeded = _view.map(
    (view) => view is StationTransition,
  );

  @override
  void dispose() {
    isTickNeeded.dispose();
    _view.dispose();
  }

  @override
  Shot decorate(
    Shot shot, {
    required ScrollScript script,
    required double elapsedSeconds,
    required double secondsSinceLastFrame,
  }) {
    if (script.stations.length == 1) return shot;

    final (:pageOffset, :pageDestination, :isMotionReduced) = inputs.value;
    final targetIndex = script.stationIndexAt(pageDestination ?? pageOffset);
    var view = _view.value ?? StillView(targetIndex);
    final canChange = view is! StationTransition || view.canChange;
    if (!view.canEndAt(targetIndex) && canChange) {
      view = transitionFor((
        from: view,
        toIndex: targetIndex,
        isMotionReduced: isMotionReduced,
      ));
    }
    if (view case final StationTransition transition) {
      view = transition.next(targetIndex, secondsSinceLastFrame);
    }
    _view.value = view;
    return view.shot(shot, script, pageOffset);
  }
}

/// [pageDestination] is where the site's own scroll animation takes the page,
/// while one runs.
typedef StationChangeInputs = ({
  double pageOffset,
  double? pageDestination,
  bool isMotionReduced,
});
