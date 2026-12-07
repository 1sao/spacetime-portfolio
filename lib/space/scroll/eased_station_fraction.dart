import 'package:flutter/foundation.dart';

import '../easing.dart';
import 'scroll_script.dart';

/// The fraction of an effect that the shown station gets, from 0 for none to 1
/// for all of it. It eases as the station changes, so the effect fades in and
/// out. The first station's fraction applies at once.
class EasedStationFraction {
  EasedStationFraction(this.fractionOf, {required this.halfLifeSeconds});

  final double Function(PositionedStation station) fractionOf;

  final double halfLifeSeconds;

  double get value => _value ?? 0;

  /// Null until the first station, so that the effect does not fade in when the
  /// page opens.
  double? _value;
  var _target = 0.0;

  ValueListenable<bool> get isChanging => _isChanging;
  final _isChanging = ValueNotifier(false);

  void follow(PositionedStation station, {required double seconds}) {
    _target = fractionOf(station);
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
