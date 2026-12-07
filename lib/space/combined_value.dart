import 'package:flutter/foundation.dart';

/// A value made from the values of other listenables. It changes when they
/// do, and notifies only when the made value changes.
class CombinedValue<T> extends ChangeNotifier implements ValueListenable<T> {
  CombinedValue._(this._sources, this._make) : _value = _make() {
    for (final source in _sources) {
      source.addListener(_update);
    }
  }

  final List<Listenable> _sources;
  final T Function() _make;

  @override
  T get value => _value;
  T _value;

  void _update() {
    final value = _make();
    if (value == _value) return;
    _value = value;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final source in _sources) {
      source.removeListener(_update);
    }
    super.dispose();
  }
}

extension MappedValue<A> on ValueListenable<A> {
  CombinedValue<T> map<T>(T Function(A value) make) =>
      CombinedValue._([this], () => make(value));
}

CombinedValue<T> combine2<A, B, T>(
  ValueListenable<A> a,
  ValueListenable<B> b,
  T Function(A a, B b) make,
) => CombinedValue._([a, b], () => make(a.value, b.value));

CombinedValue<T> combine3<A, B, C, T>(
  ValueListenable<A> a,
  ValueListenable<B> b,
  ValueListenable<C> c,
  T Function(A a, B b, C c) make,
) => CombinedValue._([a, b, c], () => make(a.value, b.value, c.value));
