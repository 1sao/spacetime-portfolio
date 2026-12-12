import 'package:flutter/foundation.dart';

import 'demo_moment.dart';

typedef MomentPlayer<M extends DemoMoment> = Future<void> Function(M moment);

/// Plays the moments of one app demo, through the player that the demo's
/// screen attaches.
class MomentController<M extends DemoMoment> {
  MomentPlayer<M>? _player;
  final _playingMoment = ValueNotifier<M?>(null);
  var _isDisposed = false;

  /// The moment that plays now, or null.
  ValueListenable<M?> get playingMoment => _playingMoment;

  void attach(MomentPlayer<M> player) {
    assert(_player == null, 'A moment controller has one player at a time.');
    _player = player;
  }

  void detach(MomentPlayer<M> player) {
    if (identical(_player, player)) _player = null;
  }

  /// Plays [moment], and completes when it ends. Does nothing while another
  /// moment plays, or while no player is attached.
  Future<void> play(M moment) async {
    final player = _player;
    if (player == null || _playingMoment.value != null) return;
    _playingMoment.value = moment;
    try {
      await player(moment);
    } finally {
      if (!_isDisposed) _playingMoment.value = null;
    }
  }

  void dispose() {
    _isDisposed = true;
    _player = null;
    _playingMoment.dispose();
  }
}
