import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../space/clocks.dart';
import '../viewport/lifecycle_resumed.dart';
import '../viewport/motion.dart';
import 'framing/scroll_script_provider.dart';
import 'is_reading.dart';
import 'page_scroll.dart';
import 'ref_value_listenable.dart';

/// The time runs on across the ticker's stops and across rebuilds of the frame.
final sceneClockProvider = Provider.autoDispose<SceneClock>((ref) {
  final isReading = ref.watch(isReadingProvider);
  final script = ref.valueListenable(scrollScriptProvider);
  final pageOffset = ref.watch(pageScrollControllerProvider).pageOffset;
  final clock = SceneClock(
    isMotionReduced: () => ref.read(isMotionReducedProvider),
    // On the Landing the bodies are a few art pixels across, where a turning
    // surface looks noisy. They turn there only when highlighted.
    isSpinHeld: () =>
        isReading.value || script.value.isLandingAt(pageOffset.value),
    twinkleStepsPerSecond: () => isReading.value
        ? _twinkleStepsPerSecondWhileReading
        : _twinkleStepsPerSecond,
  );
  // TODO: Stop the clock while another page, such as the license page,
  //  covers the site's page. The scene is not drawn then, but it still ticks.
  // TODO: Look into redrawing less of the scene while the visitor reads. The
  //  clock ticks on every refresh then, so the whole scene is drawn again,
  //  though only the stars' twinkle changes, about 1.5 times a second.
  clock.addTickReason(ref.valueListenable(isLifecycleResumedProvider));
  ref.onDispose(clock.dispose);
  return clock;
});

const _twinkleStepsPerSecond = 6.0;
const _twinkleStepsPerSecondWhileReading = 1.5;

/// Counts the seconds that the scene has run, and the spin drift and the
/// twinkle steps that they add. It ticks while one or more of its tick reasons
/// are true.
class SceneClock extends ChangeNotifier implements ValueListenable<SceneTime> {
  SceneClock({
    required this._isMotionReduced,
    required this._isSpinHeld,
    required this._twinkleStepsPerSecond,
  });

  final bool Function() _isMotionReduced;
  final bool Function() _isSpinHeld;
  final double Function() _twinkleStepsPerSecond;
  final _spinDrift = SpinDrift();
  late final _ticker = _PausableTicker(_tick);
  final _tickReasons = <ValueListenable<bool>>[];

  @override
  SceneTime get value => _value;
  var _value = const SceneTime(elapsedSeconds: 0, spinDrift: 0);

  // Added up tick by tick, because the rate changes when the visitor starts
  // or stops reading. The elapsed time times the rate would jump then.
  var _twinkleSteps = 0.0;

  void addTickReason(ValueListenable<bool> isTickNeeded) {
    _tickReasons.add(isTickNeeded);
    isTickNeeded.addListener(_update);
    _update();
  }

  void removeTickReason(ValueListenable<bool> isTickNeeded) {
    _tickReasons.remove(isTickNeeded);
    isTickNeeded.removeListener(_update);
    _update();
  }

  void _update() {
    if (_tickReasons.any((isTickNeeded) => isTickNeeded.value)) {
      _ticker.start(from: _value.elapsedSeconds);
    } else {
      _ticker.stop();
    }
  }

  void _tick(double elapsedSeconds) {
    final seconds = elapsedSeconds - _value.elapsedSeconds;
    if (!_isMotionReduced() && !_isSpinHeld()) _spinDrift.advance(seconds);
    _twinkleSteps += seconds * _twinkleStepsPerSecond();
    _value = SceneTime(
      elapsedSeconds: elapsedSeconds,
      spinDrift: _spinDrift.value,
      twinkleStep: _twinkleSteps.floor(),
    );
    notifyListeners();
  }

  @override
  void dispose() {
    for (final isTickNeeded in _tickReasons) {
      isTickNeeded.removeListener(_update);
    }
    _ticker.dispose();
    super.dispose();
  }
}

/// The seconds that the scene has run, and the spin drift and the twinkle
/// steps that they added.
@immutable
class SceneTime {
  const SceneTime({
    required this.elapsedSeconds,
    required this.spinDrift,
    this.twinkleStep = 0,
  });

  final double elapsedSeconds;
  final double spinDrift;

  /// How many steps the stars' twinkle animation has advanced. A star takes
  /// many steps for one twinkle, and each star starts at a different step.
  final int twinkleStep;
}

/// A ticker that preserves time between pauses.
/// An actual [Ticker] counts from zero each time it starts.
class _PausableTicker {
  _PausableTicker(this._onTick);

  final void Function(double elapsedSeconds) _onTick;
  late final _ticker = Ticker(
    (sinceStart) =>
        _onTick(_elapsedSecondsAtStart + sinceStart.inFractionalSeconds),
  );
  var _elapsedSecondsAtStart = 0.0;

  void start({required double from}) {
    if (_ticker.isActive) return;
    _elapsedSecondsAtStart = from;
    _ticker.start();
  }

  void stop() => _ticker.stop();

  void dispose() => _ticker.dispose();
}

extension _FractionalSeconds on Duration {
  double get inFractionalSeconds =>
      inMicroseconds / Duration.microsecondsPerSecond;
}
