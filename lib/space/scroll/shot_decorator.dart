import 'package:flutter/foundation.dart';

import 'scroll_script.dart';

/// Changes the [Shot] that a [ScrollScript] gives at each new frame.
abstract interface class ShotDecorator {
  /// [elapsedSeconds] is the seconds that the scene has run, and
  /// [secondsSinceLastFrame] the part of them since the last call.
  /// [secondsSinceLastFrame] is 0 for a frame between two ticks, such as
  /// after a scroll event.
  Shot decorate(
    Shot shot, {
    required ScrollScript script,
    required double elapsedSeconds,
    required double secondsSinceLastFrame,
  });

  /// Whether the decorator needs more frames to finish a change, such as a
  /// glide to the page's offset. The scene's clock ticks while it is true.
  ValueListenable<bool> get isTickNeeded;

  void dispose();
}
