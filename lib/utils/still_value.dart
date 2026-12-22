import 'dart:async';

import 'package:flutter/foundation.dart';

extension Stillness on Listenable {
  /// Whether this has not notified for [duration]. It starts false, as if this
  /// had just notified.
  StillValue stillFor(Duration duration) => StillValue._(this, duration);
}

/// See [Stillness.stillFor].
class StillValue extends ChangeNotifier implements ValueListenable<bool> {
  StillValue._(this._source, this._duration) {
    _source.addListener(_restart);
    _timer = Timer(_duration, _settle);
  }

  final Listenable _source;
  final Duration _duration;
  late Timer _timer;

  @override
  bool get value => _value;
  var _value = false;

  void _restart() {
    _timer.cancel();
    _timer = Timer(_duration, _settle);
    _set(false);
  }

  void _settle() => _set(true);

  void _set(bool value) {
    if (value == _value) return;
    _value = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer.cancel();
    _source.removeListener(_restart);
    super.dispose();
  }
}
