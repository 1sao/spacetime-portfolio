import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The time runs on across the ticker's stops and across rebuilds of the frame.
final sceneClockProvider = Provider.autoDispose<SceneClock>((ref) {
  final clock = SceneClock();
  ref.onDispose(clock.dispose);
  return clock;
});

/// Counts the seconds that the scene has run. It ticks while one or more of its
/// tick reasons are true.
class SceneClock extends ChangeNotifier implements ValueListenable<double> {
  late final _ticker = _PausableTicker(_tick);
  final _tickReasons = <ValueListenable<bool>>[];

  @override
  double get value => _elapsedSeconds;
  var _elapsedSeconds = 0.0;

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
      _ticker.start(from: _elapsedSeconds);
    } else {
      _ticker.stop();
    }
  }

  void _tick(double elapsedSeconds) {
    _elapsedSeconds = elapsedSeconds;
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
