import 'package:flutter/foundation.dart';

import '../easing.dart';
import 'scroll_script.dart';

/// The fraction of an effect that the shown cue gets, from 0 for none to 1
/// for all of it. It eases as the cue changes, so the effect fades in and
/// out. The first cue's fraction applies at once.
class EasedCueFraction {
  EasedCueFraction(this.fractionOf, {required this.halfLifeSeconds});

  final double Function(Cue cue) fractionOf;

  final double halfLifeSeconds;

  double get value => _value ?? 0;

  /// Null until the first cue, so that the effect does not fade in when the
  /// page opens.
  double? _value;
  var _target = 0.0;

  ValueListenable<bool> get isChanging => _isChanging;
  final _isChanging = ValueNotifier(false);

  void follow(Cue cue, {required double seconds}) {
    _target = fractionOf(cue);
    final value = _value;
    if (value == null) {
      _value = _target;
    } else {
      final eased = value.approached(
        _target,
        seconds: seconds,
        halfLifeSeconds: halfLifeSeconds,
      );
      _value = (_target - eased).abs() < _maxSettledGap ? _target : eased;
    }
    _isChanging.value = _value != _target;
  }

  void clear() {
    _value = _target = 0;
    _isChanging.value = false;
  }

  void dispose() => _isChanging.dispose();
}

const _maxSettledGap = 1e-3;
