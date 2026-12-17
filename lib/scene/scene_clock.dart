import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../space/clocks.dart';
import '../viewport/lifecycle_resumed.dart';
import '../viewport/motion.dart';
import 'reading_stillness.dart';
import 'ref_value_listenable.dart';

/// The time runs on across the ticker's stops and across rebuilds of the frame.
final sceneClockProvider = Provider.autoDispose<SceneClock>((ref) {
  final stillness = ref.watch(readingStillnessProvider);
  final clock = SceneClock(
    isMotionReduced: () => ref.read(isMotionReducedProvider),
    isSpinHeld: () => stillness.isHeld.value,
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

/// Counts the seconds that the scene has run, and the spin drift that they
/// add. It ticks while one or more of its tick reasons are true.
class SceneClock extends ChangeNotifier implements ValueListenable<SceneTime> {
  SceneClock({required this._isMotionReduced, required this._isSpinHeld});

  final bool Function() _isMotionReduced;
  final bool Function() _isSpinHeld;
  final _spinDrift = SpinDrift();
  late final _ticker = _PausableTicker(_tick);
  final _tickReasons = <ValueListenable<bool>>[];

  @override
  SceneTime get value => _value;
  var _value = const SceneTime(elapsedSeconds: 0, spinDrift: 0);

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
    _value = SceneTime(
      elapsedSeconds: elapsedSeconds,
      spinDrift: _spinDrift.value,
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

/// The seconds that the scene has run, and the spin drift they added.
@immutable
class SceneTime {
  const SceneTime({required this.elapsedSeconds, required this.spinDrift});

  final double elapsedSeconds;
  final double spinDrift;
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
