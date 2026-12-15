import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/scroll/default_station_transition.dart';
import 'package:spacetime_portfolio/space/scroll/scroll_script.dart';
import 'package:spacetime_portfolio/space/scroll/station_change_shot_decorator.dart';
import 'package:spacetime_portfolio/space/scroll/station_crossfade.dart';
import 'package:vector_math/vector_math_64.dart';

import '../../frames.dart';
import 'scripts.dart';

void main() {
  final script = wideWindowScript();
  final stations = script.stations;

  test('between two sections, the scene turns soft, then the old view '
      'fades into the new one, then the scene turns sharp', () {
    final run = _ChangeRun(script, page: stations[1].middleOffset)..frame(0);
    run.page = stations[2].middleOffset;

    final shots = run.framesUntilSettled().toList();

    final crossfadeStart = shots.indexWhere(
      (shot) => shot.outgoingShot != null,
    );
    final crossfadeEnd = shots.lastIndexWhere(
      (shot) => shot.outgoingShot != null,
    );
    expect(crossfadeStart, greaterThan(0));
    final softest = shots[crossfadeStart - 1].softness;
    expect(softest.isSharp, isFalse);
    for (final shot in shots.take(crossfadeStart)) {
      expect(shot.station, same(stations[1]));
    }
    for (final shot in shots.getRange(crossfadeStart, crossfadeEnd + 1)) {
      expect(shot.station, same(stations[2]));
      expect(shot.outgoingShot!.shot.station, same(stations[1]));
      expect(shot.softness, softest);
    }
    for (final shot in shots.skip(crossfadeEnd + 1)) {
      expect(shot.station, same(stations[2]));
    }
    expect(shots.last.softness.isSharp, isTrue);
  });

  test('without softening, the scene stays sharp and the old view fades at '
      'once', () {
    final run = _ChangeRun(
      script,
      page: stations[1].middleOffset,
      softening: .none,
    )..frame(0);
    run.page = stations[2].middleOffset;

    final shots = run.framesUntilSettled().toList();

    expect(shots.first.outgoingShot, isNotNull);
    expect(shots.every((shot) => shot.softness.isSharp), isTrue);
    expect(shots.last.station, same(stations[2]));
  });

  test('when the visitor turns back during a crossfade, the old view comes '
      'back with no jump', () {
    final run = _ChangeRun(script, page: stations[1].middleOffset)..frame(0);
    run.page = stations[2].middleOffset;
    var shot = run.frame(frameSeconds);
    while (shot.outgoingShot == null || shot.outgoingShot!.opacity > 0.5) {
      shot = run.frame(frameSeconds);
    }
    run.page = stations[1].middleOffset;

    var lastShown = _shownPartOf(stations[1], shot);
    for (final shot in run.framesUntilSettled()) {
      final shown = _shownPartOf(stations[1], shot);
      // A whole crossfade takes about 20 frames.
      expect((shown - lastShown).abs(), lessThan(0.1));
      lastShown = shown;
    }
    expect(lastShown, 1);
  });

  test('when the visitor scrolls on to a third station during a crossfade, '
      'the scene stays soft until the next crossfade', () {
    final run = _ChangeRun(script, page: stations[1].middleOffset)..frame(0);
    run.page = stations[2].middleOffset;
    var shot = run.frame(frameSeconds);
    while (shot.outgoingShot == null) {
      shot = run.frame(frameSeconds);
    }
    run.page = stations[3].middleOffset;

    final shots = run.framesUntilSettled().toList();

    final nextCrossfadeStart = shots.indexWhere(
      (shot) => shot.station == stations[3] && shot.outgoingShot != null,
    );
    expect(nextCrossfadeStart, greaterThan(0));
    for (final shot in shots.take(nextCrossfadeStart)) {
      expect(shot.softness.isSharp, isFalse);
    }
    expect(
      shots[nextCrossfadeStart].outgoingShot!.shot.station,
      same(stations[2]),
    );
    expect(shots.last.station, same(stations[3]));
  });

  test('when the visitor scrolls on to a third station before the fade, '
      'and back during the next fade, the scene turns sharp only once', () {
    final run = _ChangeRun(script, page: stations[1].middleOffset)..frame(0);
    run.page = stations[2].middleOffset;
    run.frame(frameSeconds);
    run.page = stations[3].middleOffset;
    var shot = run.frame(frameSeconds);
    while (shot.outgoingShot == null) {
      shot = run.frame(frameSeconds);
    }
    run.page = stations[2].middleOffset;

    final shots = run.framesUntilSettled().toList();

    // A larger scale is a sharper scene.
    final scales = [for (final shot in shots) shot.softness.scale];
    final sharpeningStart = scales.indexed
        .skip(1)
        .firstWhere((frame) => frame.$2 > scales[frame.$1 - 1])
        .$1;
    for (var index = sharpeningStart; index < scales.length; index++) {
      expect(
        scales[index],
        greaterThanOrEqualTo(scales[index - 1]),
        reason: 'frame $index',
      );
    }
    expect(shots.last.station, same(stations[2]));
  });

  test('when the visitor scrolls up to the Landing during a crossfade, the '
      'scene stays soft and the Landing fades in', () {
    final run = _ChangeRun(script, page: stations[3].middleOffset)..frame(0);
    run.page = stations[2].middleOffset;
    while (run.frame(frameSeconds).outgoingShot == null) {}
    run.page = 0;

    final shots = run.framesUntilSettled().toList();

    final scales = [for (final shot in shots) shot.softness.scale];
    final sharpening = List.generate(
      scales.length,
      (index) => index,
    ).firstWhere((index) => index > 0 && scales[index] > scales[index - 1]);
    final rest = scales.skip(sharpening - 1);
    expect(scales.take(sharpening), everyElement(scales.first));
    expect(rest, orderedEquals([...rest]..sort()));
    expect(
      shots.any(
        (shot) => shot.station == stations[0] && shot.outgoingShot != null,
      ),
      isTrue,
    );
    expect(shots.last.station, same(stations[0]));
  });

  test('when the visitor turns back during a flight from the Landing, the '
      'camera turns back with no jump', () {
    final run = _ChangeRun(script, page: 0)..frame(0);
    run.page = stations[1].middleOffset;
    var position = run.frame(frameSeconds).camera.position;
    var lastStep = 0.0;
    for (var seconds = 0.0; seconds < 0.6; seconds += frameSeconds) {
      final next = run.frame(frameSeconds).camera.position;
      lastStep = next.distanceTo(position);
      position = next;
    }
    run.page = 0;

    final shots = run.framesUntilSettled().toList();

    for (final shot in shots.take(10)) {
      final step = shot.camera.position.distanceTo(position);
      // The flight turns back from the speed it had.
      expect(step, lessThan(2 * lastStep));
      position = shot.camera.position;
    }
    expect(shots.last.station, same(stations[0]));
  });

  test('with reduced motion, the Landing fades into a section with no '
      'flight', () {
    final run = _ChangeRun(script, page: 0, isMotionReduced: true);
    final landing = run.frame(0).camera.position;
    run.page = stations[1].middleOffset;

    final shots = run.framesUntilSettled().toList();

    final section = shots.last.camera.position;
    bool isStill(Vector3 position) =>
        position.distanceTo(landing) < 1e-6 ||
        position.distanceTo(section) < 1e-6;
    expect(shots.any((shot) => shot.outgoingShot != null), isTrue);
    for (final shot in shots) {
      expect(isStill(shot.camera.position), isTrue);
      if (shot.outgoingShot case (:final shot, opacity: _)) {
        expect(isStill(shot.camera.position), isTrue);
      }
    }
  });
}

/// How much of [station]'s view [shot] shows: 0 is none, 1 is all.
double _shownPartOf(PositionedStation station, Shot shot) {
  final outgoingOpacity = shot.outgoingShot?.opacity ?? 0;
  if (shot.station == station) return 1 - outgoingOpacity;
  if (shot.outgoingShot?.shot.station == station) return outgoingOpacity;
  return 0;
}

/// A [StationChangeShotDecorator] after a page whose offset a test sets.
class _ChangeRun {
  _ChangeRun(
    this.script, {
    required double page,
    bool isMotionReduced = false,
    this.softening = .soft,
  }) : _inputs = ValueNotifier((
         pageOffset: page,
         pageDestination: null,
         isMotionReduced: isMotionReduced,
       ));

  final ScrollScript script;
  final CrossfadeSoftening softening;
  final ValueNotifier<StationChangeInputs> _inputs;
  late final _decorator = StationChangeShotDecorator(
    _inputs,
    transitionFor: (change) =>
        defaultStationTransition(change, softening: softening),
  );

  double get page => _inputs.value.pageOffset;
  set page(double offset) => _inputs.value = (
    pageOffset: offset,
    pageDestination: null,
    isMotionReduced: _inputs.value.isMotionReduced,
  );

  var _elapsedSeconds = 0.0;

  /// The shots at each frame until the decorator needs no more ticks. Fails
  /// if that takes 5 s or more.
  Iterable<Shot> framesUntilSettled() sync* {
    var seconds = 0.0;
    do {
      yield frame(frameSeconds);
      seconds += frameSeconds;
      expect(seconds, lessThan(5));
    } while (_decorator.isTickNeeded.value);
  }

  /// The decorator's shot at the next frame, [seconds] after the last.
  Shot frame(double seconds) {
    _elapsedSeconds += seconds;
    return _decorator.decorate(
      script.shotAt(page, spinDrift: 0),
      script: script,
      elapsedSeconds: _elapsedSeconds,
      secondsSinceLastFrame: seconds,
    );
  }
}
