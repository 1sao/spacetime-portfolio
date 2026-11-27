import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/range.dart';
import 'package:spacetime_portfolio/space/scroll/camera_route.dart';
import 'package:spacetime_portfolio/space/scroll/glide_shot_decorator.dart';
import 'package:spacetime_portfolio/space/scroll/hold_lines.dart';
import 'package:spacetime_portfolio/space/scroll/hold_offsets.dart';
import 'package:spacetime_portfolio/space/scroll/scroll_script.dart';
import 'package:vector_math/vector_math_64.dart';

import '../../frames.dart';
import '../../matchers.dart';
import '../station/stations.dart';
import 'scripts.dart';

void main() {
  final script = wideWindowScript();
  final holds = script.cues.whereType<Hold>().toList();

  test('a drift lags the page while it scrolls, and settles on the page '
      'after it stops', () {
    final start = holds[1].scrollOffsets.end - 100;
    final stop = holds.last.scrollOffsets.start;
    final run = _GlideRun(script, page: start);

    for (var seconds = 0.0; seconds < 0.5; seconds += frameSeconds) {
      run.page = mix(start, stop, seconds / 0.5);
      run.frame(frameSeconds);
    }
    run.page = stop;
    expect(run.frame(frameSeconds).cue, isNot(same(script.cueAt(stop))));

    var secondsAfterStop = 0.0;
    while (run.glide.isTickNeeded.value) {
      run.frame(frameSeconds);
      secondsAfterStop += frameSeconds;
      expect(secondsAfterStop, lessThan(5));
    }

    expect(
      run
          .frame(frameSeconds)
          .camera
          .forward
          .angleTo(script.shotAt(stop, spinDrift: 0).camera.forward),
      nearlyZeroAngle,
    );
  });

  test('a drift turns only one way during a light fling past two close '
      'stations', () {
    const viewHeight = 1000.0;
    final closeScript = ScrollScript(
      stations: wideWindowStations(),
      holdOffsets: holdOffsetsFor(
        sectionTops: [600, 1100, 3500, 4700, 5100],
        viewHeight: viewHeight,
        maxScroll: 5200,
        lines: HoldLines.besidePanel,
      ),
      route: const CameraRoute.aroundTheHole(),
      viewHeight: viewHeight,
    );

    for (final end in [700.0, 1000.0, 1300.0]) {
      final run = _GlideRun(closeScript, page: 0);
      var look = run.frame(0).camera.forward;
      Vector3? lastAxis;
      for (
        var seconds = _fastFrameSeconds;
        seconds < 3;
        seconds += _fastFrameSeconds
      ) {
        // Scroll events can come less often than frames.
        if ((seconds / _fastFrameSeconds).round().isEven) {
          run.page = end * (1 - math.exp(-seconds / 0.2));
        }
        final forward = run.frame(_fastFrameSeconds).camera.forward;
        final axis = look.cross(forward);
        if (lastAxis != null && axis.length > 1e-6 && lastAxis.length > 1e-6) {
          expect(
            axis.normalized().dot(lastAxis.normalized()),
            greaterThan(-0.2),
            reason: 'to $end px, ${_at(seconds)}',
          );
        }
        lastAxis = axis;
        look = forward;
      }
    }
  });

  test('a drift does not swing back up with the page through the moves'
      ' of a fling', () {
    final bottom = holds.last.scrollOffsets.end;
    final run = _GlideRun(script, page: bottom);
    var look = run.frame(0).camera.forward;

    for (var seconds = frameSeconds; seconds < 3; seconds += frameSeconds) {
      run.page = bottom * math.exp(-seconds / 0.35);
      final forward = run.frame(frameSeconds).camera.forward;
      expect(look.angleTo(forward), lessThan(radians(5)), reason: _at(seconds));
      look = forward;
    }
  });

  test('during a fling that slows into a station, the camera turns only '
      'toward it, and does not stop before it gets there', () {
    final stop = holds[3].scrollOffsets.start + 60;
    final end = script.shotAt(stop, spinDrift: 0).camera.forward;
    final run = _GlideRun(script, page: 0);

    final frames = run.fling(stop: stop, slowdownSeconds: 0.35).toList();

    var nearest = frames.first.forward.angleTo(end);
    for (final (:seconds, :forward) in frames) {
      final angleLeft = forward.angleTo(end);
      expect(angleLeft, lessThan(nearest + 0.02), reason: _at(seconds));
      nearest = math.min(nearest, angleLeft);
    }

    var hasStarted = false;
    for (final (:seconds, :forward, :turnSpeed) in _turnSpeeds(frames)) {
      hasStarted |= turnSpeed > 0.2;
      if (hasStarted && forward.angleTo(end) > 0.05) {
        expect(turnSpeed, greaterThan(0.05), reason: _at(seconds));
      }
    }
    expect(frames.last.forward.angleTo(end), nearlyZeroAngle);
  });

  test('when the page stops during a drift, the camera does not slow down '
      'before it gets there', () {
    final stop = holds[3].scrollOffsets.start + 60;
    final end = script.shotAt(stop, spinDrift: 0).camera.forward;
    final run = _GlideRun(script, page: 0);

    final frames = run.fling(stop: stop, slowdownSeconds: 0.25).toList();

    var lastTurnSpeed = 0.0;
    for (final (:seconds, :forward, :turnSpeed) in _turnSpeeds(frames)) {
      if (lastTurnSpeed > 0.2 && forward.angleTo(end) > 0.2) {
        expect(
          turnSpeed,
          greaterThan(0.5 * lastTurnSpeed),
          reason: _at(seconds),
        );
      }
      lastTurnSpeed = turnSpeed;
    }
    expect(frames.last.forward.angleTo(end), nearlyZeroAngle);
  });

  test('a drift turns only one way toward where a scroll animation that '
      'eases in ends, with normal and with short holds', () {
    final shortHolds = ScrollScript(
      stations: wideWindowStations(),
      holdOffsets: [
        const Range(0, 0),
        for (final hold in holds.skip(1))
          Range(hold.scrollOffsets.start, hold.scrollOffsets.start + 40),
      ],
      route: const CameraRoute.aroundTheHole(),
      viewHeight: wideWindowViewHeight,
    );
    for (final (name, script) in [
      ('', script),
      ('short holds, ', shortHolds),
    ]) {
      for (final hold in script.cues.whereType<Hold>().skip(1).take(4)) {
        final end = hold.scrollOffsets.start;
        final reason = '${name}to ${hold.scrollOffsets}';
        final run = _GlideRun(script, page: 0);
        var look = run.frame(0).camera.forward;
        Vector3? lastAxis;

        for (
          var seconds = frameSeconds;
          seconds < 1.4;
          seconds += frameSeconds
        ) {
          final progress = math.min(1.0, seconds / 0.9);
          run
            ..page = end * Curves.easeInOutCubic.transform(progress)
            ..destination = progress < 1 ? end : null;
          final forward = run.frame(frameSeconds).camera.forward;
          final axis = look.cross(forward);
          if (lastAxis != null &&
              axis.length > 1e-6 &&
              lastAxis.length > 1e-6) {
            expect(
              axis.normalized().dot(lastAxis.normalized()),
              greaterThan(-0.2),
              reason: '$reason, ${_at(seconds)}',
            );
          }
          lastAxis = axis;
          look = forward;
        }

        expect(run.glide.isTickNeeded.value, isFalse, reason: reason);
      }
    }
  });

  test('with reduced motion, the camera is where the page puts it', () {
    final run = _GlideRun(script, page: 0, isMotionReduced: true);
    final contact = holds[4].scrollOffsets.start;

    run.page = contact;

    expect(
      run
          .frame(frameSeconds)
          .camera
          .forward
          .angleTo(script.shotAt(contact, spinDrift: 0).camera.forward),
      nearlyZeroAngle,
    );
    expect(run.glide.isTickNeeded.value, isFalse);
  });
}

/// One frame at 120 frames per second.
const _fastFrameSeconds = 1 / 120;

String _at(double seconds) => 'at ${seconds.toStringAsFixed(3)} s';

/// How fast the camera turns in [frames], in rad per second, over each
/// 0.1 s.
List<({double seconds, Vector3 forward, double turnSpeed})> _turnSpeeds(
  List<({double seconds, Vector3 forward})> frames,
) {
  const framesPerCheck = 12;
  return [
    for (var i = framesPerCheck; i < frames.length; i += framesPerCheck)
      (
        seconds: frames[i].seconds,
        forward: frames[i].forward,
        turnSpeed:
            frames[i - framesPerCheck].forward.angleTo(frames[i].forward) /
            (frames[i].seconds - frames[i - framesPerCheck].seconds),
      ),
  ];
}

/// A [GlideShotDecorator] after a page whose offset a test sets.
class _GlideRun {
  _GlideRun(this.script, {required double page, bool isMotionReduced = false})
    : _inputs = ValueNotifier((
        pageOffset: page,
        pageDestination: null,
        isMotionReduced: isMotionReduced,
      ));

  final ScrollScript script;
  final ValueNotifier<GlideInputs> _inputs;
  late final glide = GlideShotDecorator(_inputs);

  double get page => _inputs.value.pageOffset;
  set page(double offset) => _inputs.value = (
    pageOffset: offset,
    pageDestination: destination,
    isMotionReduced: _inputs.value.isMotionReduced,
  );

  double? get destination => _inputs.value.pageDestination;
  set destination(double? offset) => _inputs.value = (
    pageOffset: page,
    pageDestination: offset,
    isMotionReduced: _inputs.value.isMotionReduced,
  );

  var _elapsedSeconds = 0.0;

  /// The camera's direction at each frame of a fling from where the page
  /// is to [stop], for 5 s at 120 frames per second. The fling slows down:
  /// each [slowdownSeconds], the distance left gets e times shorter.
  Iterable<({double seconds, Vector3 forward})> fling({
    required double stop,
    required double slowdownSeconds,
  }) sync* {
    final start = page;
    yield (seconds: 0, forward: frame(0).camera.forward);
    for (var step = 1; step < 5 / _fastFrameSeconds; step++) {
      final seconds = step * _fastFrameSeconds;
      // Scroll events can come less often than frames.
      if (step.isEven) {
        final progress = 1 - math.exp(-seconds / slowdownSeconds);
        page = mix(start, stop, progress).roundToDouble();
      }
      yield (
        seconds: seconds,
        forward: frame(_fastFrameSeconds).camera.forward,
      );
    }
  }

  /// The glide's shot at the next frame, [seconds] after the last.
  Shot frame(double seconds) {
    _elapsedSeconds += seconds;
    return glide.decorate(
      script.shotAt(page, spinDrift: 0),
      script: script,
      elapsedSeconds: _elapsedSeconds,
      secondsSinceLastFrame: seconds,
    );
  }
}
